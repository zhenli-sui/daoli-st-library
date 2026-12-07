(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PortQcCycleBreakdown
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·港口与散货码头
 * 功能 (Function)       :
 *   岸桥单次作业循环的时间分解与瓶颈段识别。
 *     四段：起升（带货上行）、小车横移、下降（对位落箱）、对位调整（微动/等待）。
 *     输出各段占比与理论小时效率，并指出最大段——瓶颈段决定改进方向：
 *     起升段瓶颈要提电机/减载，小车瓶颈要改双小车，对位段瓶颈是自动化/司机技能问题。
 *     注意：对位段超过 35% 通常不是设备问题而是"等集卡"，属外部约束，
 *     本件给出信号但不做归因判定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18435（港口装卸术语）、JTS 165（海港总体设计规范）装卸能力与泊位通过能力章节、GB 16994（油码头安全）富余水深惯例、PIANC WG 报告（岸电与港口排放）；公式形式在件内注释给出
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 四段时间 s（0.5..180）；输出占比 % 与瓶颈段编号 1..4
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fHoistUpSec    : REAL                   ｜ 起升带货时间 s
// [IN  ] fTrolleySec    : REAL                   ｜ 小车横移时间 s
// [IN  ] fHoistDownSec  : REAL                   ｜ 下降落箱时间 s
// [IN  ] fAlignSec      : REAL                   ｜ 对位与等待时间 s
// [OUT ] fCycleSec      : REAL                   ｜ 理论循环时间 s
// [OUT ] fMovesHour     : REAL                   ｜ 理论小时效率 moves/h
// [OUT ] nBottleneck    : INT                    ｜ 瓶颈段编号 1 起升/2 横移/3 下降/4 对位
// [OUT ] fMaxSharePct   : REAL                   ｜ 瓶颈段占比 %
// [OUT ] bWaitBound     : BOOL                   ｜ 对位段占比超 35%（疑等集卡）
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] fShare         : REAL                   ｜ 逐段占比中间量 %
// 计算口径 / formula: cycle = Σt ；share_i = t_i/cycle ；moves/h = 3600/cycle
// 调用示例 / usage:
//   bV := FC_DL_PortQcCycleBreakdown(fHoistUpSec := 22.0, fTrolleySec := 18.0,
//             fHoistDownSec := 20.0, fAlignSec := 25.0,
//             fCycleSec => fC, fMovesHour => fM, nBottleneck => nB, fMaxSharePct => fS,
//             bWaitBound => bW, bOk => bOk);
//     // 循环 85 s → 42.4 moves/h；瓶颈为对位段 29.4%，未超 35%
// 扫描周期 / scan:  每周或每次节拍改善前测一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PortQcCycleBreakdown : BOOL
VAR_INPUT
    fHoistUpSec    : REAL                  ;  // 起升带货时间 s / Loaded hoist up time
    fTrolleySec    : REAL                  ;  // 小车横移时间 s / Trolley travel time
    fHoistDownSec  : REAL                  ;  // 下降落箱时间 s / Hoist down time
    fAlignSec      : REAL                  ;  // 对位与等待时间 s / Alignment and waiting time
END_VAR
VAR_OUTPUT
    fCycleSec      : REAL                  ;  // 理论循环时间 s / Theoretical cycle time
    fMovesHour     : REAL                  ;  // 理论小时效率 moves/h / Theoretical moves per hour
    nBottleneck    : INT                   ;  // 瓶颈段编号 1 起升/2 横移/3 下降/4 对位 / Bottleneck segment id
    fMaxSharePct   : REAL                  ;  // 瓶颈段占比 % / Bottleneck share in percent
    bWaitBound     : BOOL                  ;  // 对位段占比超 35%（疑等集卡） / Alignment share above 35 percent
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fShare         : REAL                  ;  // 逐段占比中间量 % / Per-segment share in percent
END_VAR
VAR CONSTANT
    DL_SEC_HOUR          : REAL       := 3600.0        ;  // 秒每小时 / Seconds per hour
    DL_WAIT_SHARE        : REAL       := 35.0          ;  // 对位告警占比 % / Alignment warning share
    DL_SHARE_TINY        : REAL       := 1.0E-6        ;  // 占比防除零哨兵 / Share division sentinel
END_VAR

(* 段 0：出口预置 *)
FC_DL_PortQcCycleBreakdown := FALSE;
bOk := FALSE; bWaitBound := FALSE;
fCycleSec := 0.0; fMovesHour := 0.0; nBottleneck := 0; fMaxSharePct := 0.0;
fShare := 0.0;

(* 段 1：全域闸 *)
IF (fHoistUpSec < 0.5) OR (fHoistUpSec > 180.0) THEN RETURN; END_IF;      // 起升越界 / Hoist up out of range
IF (fTrolleySec < 0.5) OR (fTrolleySec > 180.0) THEN RETURN; END_IF;      // 横移越界 / Trolley out of range
IF (fHoistDownSec < 0.5) OR (fHoistDownSec > 180.0) THEN RETURN; END_IF;  // 下降越界 / Hoist down out of range
IF (fAlignSec < 0.0) OR (fAlignSec > 360.0) THEN RETURN; END_IF;          // 对位越界 / Alignment out of range

(* 段 2：合计与占比 *)
fCycleSec := fHoistUpSec + fTrolleySec + fHoistDownSec + fAlignSec;      // 循环时间 / Cycle time
IF fCycleSec <= DL_SHARE_TINY THEN RETURN; END_IF;                       // 防除零 / Division guard
fMovesHour := DL_SEC_HOUR / fCycleSec;                                   // 小时效率 / Moves per hour

(* 段 3：瓶颈段（逐段比较，相同取先出现者） *)
nBottleneck := 1;                                                        // 默认起升段 / Default first segment
fMaxSharePct := fHoistUpSec / fCycleSec * 100.0;
fShare := fTrolleySec / fCycleSec * 100.0;
IF fShare > fMaxSharePct THEN
    nBottleneck := 2; fMaxSharePct := fShare;                            // 横移段更大 / Trolley dominant
END_IF;
fShare := fHoistDownSec / fCycleSec * 100.0;
IF fShare > fMaxSharePct THEN
    nBottleneck := 3; fMaxSharePct := fShare;                            // 下降段更大 / Hoist down dominant
END_IF;
fShare := fAlignSec / fCycleSec * 100.0;
IF fShare > fMaxSharePct THEN
    nBottleneck := 4; fMaxSharePct := fShare;                            // 对位段更大 / Alignment dominant
END_IF;
bWaitBound := (fAlignSec / fCycleSec * 100.0) > DL_WAIT_SHARE;           // 疑等集卡 / Suspected truck wait
bOk := TRUE;
FC_DL_PortQcCycleBreakdown := bOk;

END_FUNCTION
