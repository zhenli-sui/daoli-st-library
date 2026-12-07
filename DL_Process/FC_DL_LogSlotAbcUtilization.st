(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LogSlotAbcUtilization
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·物流仓储·库位
 * 功能 (Function)       :
 *   立体库货位利用率与 ABC 分区健康度：总利用率 + A 类（高周转）占用率。
 *   为什么要单看 A 类：总利用率 75 % 看着健康，但 A 类占满 98 % 时，热点货位已经没有
 *   弹性，拣选会开始绕路，实际吞吐掉 20 %；总利用率把这个问题完全掩盖。
 *   A/B/C 的货位数由上层按周转率分级后传入，本件不重新分级，避免口径漂移。
 *   A 类占用 >90 % 置 bHotFull，建议触发 ABC 重排或临时溢位区。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 6543（瓦楞纸箱）、GB/T 4857 系列（运输包装件试验）、McKee 公式（纸箱抗压 BCT）、FEFCO 包装设计准则、GB/T 18354（物流术语）、GB 50072（冷库设计）、VDI 4472 / FEM 9.851（仓储与堆垛计算）、ISA-95 第 2 层（物流作业）；VDI 4472、FEM 9.851、仓储 ABC 分类管理实践
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 货位数分别 ≥0 且三类之和 ≤ 总货位；否则返回 FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nSlots        : INT                      ｜ 总货位数（>0）
// [IN  ] nUsed         : INT                      ｜ 已占用货位数
// [IN  ] nSlotA        : INT                      ｜ A 类货位数
// [IN  ] nUsedA        : INT                      ｜ A 类已占用数
// [OUT ] fUtilPct      : REAL                     ｜ 总利用率 %
// [OUT ] fUtilAPct     : REAL                     ｜ A 类占用率 %
// [OUT ] bHotFull      : BOOL                     ｜ A 类占用 >90 %
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: util% = used/slots×100；utilA% = usedA/slotA×100
// 调用示例 / usage:
//   bOk := FC_DL_LogSlotAbcUtilization(nSlots := 4000, nUsed := 3000, nSlotA := 400, nUsedA := 392,
//            fUtilPct => fU, fUtilAPct => fUA, bHotFull => bH, bOk => bV);
//   // 总 75 %、A 类 98 % → 总量看着宽松，热点已满，触发 bHotFull
// 扫描周期 / scan:  每小时一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LogSlotAbcUtilization : BOOL
VAR_INPUT
    nSlots         : INT;
    nUsed          : INT;
    nSlotA         : INT;
    nUsedA         : INT;
END_VAR
VAR_OUTPUT
    fUtilPct       : REAL;
    fUtilAPct      : REAL;
    bHotFull       : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fUtilPct := 0.0; fUtilAPct := 0.0; bHotFull := FALSE;
IF (nSlots <= 0) OR (nUsed < 0) OR (nUsed > nSlots) THEN
    FC_DL_LogSlotAbcUtilization := FALSE;
    RETURN;
END_IF;
IF (nSlotA < 0) OR (nUsedA < 0) OR (nUsedA > nSlotA) OR (nSlotA > nSlots) THEN
    FC_DL_LogSlotAbcUtilization := FALSE;
    RETURN;
END_IF;

fUtilPct := INT_TO_REAL(nUsed) / INT_TO_REAL(nSlots) * 100.0;
IF nSlotA > 0 THEN
    fUtilAPct := INT_TO_REAL(nUsedA) / INT_TO_REAL(nSlotA) * 100.0;
    bHotFull := (fUtilAPct > 90.0);
ELSE
    // 没有 A 类货位说明分级没做，不给 0 假装健康
    fUtilAPct := 0.0;
    bOk := FALSE;
    FC_DL_LogSlotAbcUtilization := bOk;
    RETURN;
END_IF;

bOk := TRUE;
FC_DL_LogSlotAbcUtilization := bOk;
END_FUNCTION
