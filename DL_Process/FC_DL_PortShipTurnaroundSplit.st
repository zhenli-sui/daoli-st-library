(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortShipTurnaroundSplit
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口与散货码头
 * 功能 (Function)       :
 *   船舶在港停时分解与可压缩量估算。
 *     停时 = 锚地等泊 + 靠泊系缆 + 装卸作业 + 等潮/等引航。
 *     非作业占比是港口服务水平的直接指标（国际先进 <15%），
 *     把"作业段"和"等待段"混成一个数字报给客户，是掩盖服务问题的最常见做法。
 *     可压缩量按经验系数取：等泊压缩 30%（靠调度窗口）、等潮压缩 20%（靠潮汐窗口规划），
 *     系缆段基本不可压缩。本件不替代实际的泊位调度排程。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18435（港口装卸术语）、JTS 165（海港总体设计规范）装卸能力与泊位通过能力章节、GB 16994（油码头安全）富余水深惯例、PIANC WG 报告（岸电与港口排放）；公式形式在件内注释给出
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 各段小时（0..240）；输出占比 % 与可压缩小时
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fWaitAnchH     : REAL                   ｜ 锚地等泊 h
// [IN  ] fBerthH        : REAL                   ｜ 靠泊系缆 h
// [IN  ] fOperH         : REAL                   ｜ 装卸作业 h
// [IN  ] fTideWaitH     : REAL                   ｜ 等潮与等引航 h
// [OUT ] fTotalH        : REAL                   ｜ 总停时 h
// [OUT ] fNonOpPct      : REAL                   ｜ 非作业段占比 %
// [OUT ] fCompressH     : REAL                   ｜ 可压缩小时 h
// [OUT ] bBad           : BOOL                   ｜ 非作业占比超 25%
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: total = Σ ；nonOp = (wait+tide)/total ；compress = 0.3·wait + 0.2·tide
// 调用示例 / usage:
//   bV := FC_DL_PortShipTurnaroundSplit(fWaitAnchH := 8.0, fBerthH := 2.0, fOperH := 20.0,
//             fTideWaitH := 3.0, fTotalH => fT, fNonOpPct => fN, fCompressH => fC,
//             bBad => bB, bOk => bOk);
//     // 总 33 h；非作业 33.3%（偏高）；可压缩 3.0 h
// 扫描周期 / scan:  每船离港后结算一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortShipTurnaroundSplit : BOOL
VAR_INPUT
    fWaitAnchH     : REAL                  ;  // 锚地等泊 h / Waiting at anchorage in hours
    fBerthH        : REAL                  ;  // 靠泊系缆 h / Berthing and mooring in hours
    fOperH         : REAL                  ;  // 装卸作业 h / Cargo operation in hours
    fTideWaitH     : REAL                  ;  // 等潮与等引航 h / Tide and pilot waiting in hours
END_VAR
VAR_OUTPUT
    fTotalH        : REAL                  ;  // 总停时 h / Total turnaround in hours
    fNonOpPct      : REAL                  ;  // 非作业段占比 % / Non-operational share in percent
    fCompressH     : REAL                  ;  // 可压缩小时 h / Compressible hours
    bBad           : BOOL                  ;  // 非作业占比超 25% / Non-operational share above 25 percent
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_WAIT_K            : REAL       := 0.30          ;  // 等泊可压缩系数 / Anchorage wait compressibility
    DL_TIDE_K            : REAL       := 0.20          ;  // 等潮可压缩系数 / Tide wait compressibility
    DL_NONOP_LIM         : REAL       := 25.0          ;  // 非作业占比告警 % / Non-operational warning share
END_VAR

(* 段 0：出口预置 *)
FC_DL_PortShipTurnaroundSplit := FALSE;
bOk := FALSE; bBad := FALSE;
fTotalH := 0.0; fNonOpPct := 0.0; fCompressH := 0.0;

(* 段 1：全域闸 *)
IF (fWaitAnchH < 0.0) OR (fWaitAnchH > 240.0) THEN RETURN; END_IF;    // 等泊越界 / Wait out of range
IF (fBerthH < 0.0) OR (fBerthH > 24.0) THEN RETURN; END_IF;           // 系缆越界 / Berthing out of range
IF (fOperH <= 0.0) OR (fOperH > 240.0) THEN RETURN; END_IF;           // 作业必须为正 / Operation must be positive
IF (fTideWaitH < 0.0) OR (fTideWaitH > 48.0) THEN RETURN; END_IF;     // 等潮越界 / Tide wait out of range

(* 段 2：计算（作业段已由闸保证 >0，总和必为正） *)
fTotalH := fWaitAnchH + fBerthH + fOperH + fTideWaitH;                // 总停时 / Total
fNonOpPct := (fWaitAnchH + fTideWaitH) / fTotalH * 100.0;             // 非作业占比 / Non-operational share
fCompressH := fWaitAnchH * DL_WAIT_K + fTideWaitH * DL_TIDE_K;        // 可压缩量 / Compressible hours
bBad := fNonOpPct > DL_NONOP_LIM;                                     // 超门限 / Above threshold
bOk := TRUE;
FC_DL_PortShipTurnaroundSplit := bOk;

END_FUNCTION
