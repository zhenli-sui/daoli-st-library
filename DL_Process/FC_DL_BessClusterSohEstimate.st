(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessClusterSohEstimate
 * 类型 (Type)           : FC（储能：SOH 双准则估计与一致性冲突检测）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能
 * 功能 (Function)       : SOH 有两条独立途径：容量法（实放电量 / 额定容量）与
 *                         内阻法（额定内阻 / 实测内阻，内阻涨则 SOH 降）。两者各有
 *                         盲区：容量法要求一次完整深放（现场常做不到），内阻法受
 *                         温度与 SOC 影响大。只看一条会得出"电池很好"或"电池很差"的
 *                         偏结论。本件双准则各算各的，取**小值**作为对外 SOH（保守，
 *                         避免把老化电池当健康继续用），同时输出两者差值：差值大于
 *                         阈值说明"内阻涨得快但容量还没掉"，是热失控前兆的常见形态，
 *                         必须报"需复检"而不是取平均掩盖。样本不足时明确不给结论。
 *                         现场价值：SOH 不再是一个拍出来的百分比，而是有依据的双证据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 36276 锂离子电池容量
 *                         保持能力与直流内阻定义、IEEE 1188 容量衰减判据独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输出 SOH 单位 %，允许超过 100（新电池实测常略高），
 *                         上限钳到 120，下限 0。bCapacityValid / bResistanceValid
 *                         由调用方按"是否完成一次有效深放/内阻测试"给出，本件不猜。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRatedAh        : REAL ｜ 额定容量（Ah）
// [IN   ] rMeasuredAh     : REAL ｜ 实测放电容量（Ah）
// [IN   ] bCapacityValid  : BOOL ｜ 容量法数据有效（已做完整深放）
// [IN   ] rRatedMilliOhm  : REAL ｜ 额定直流内阻（mΩ）
// [IN   ] rMeasuredMilliOhm : REAL ｜ 实测直流内阻（mΩ）
// [IN   ] bResistanceValid: BOOL ｜ 内阻法数据有效
// [IN   ] rConflictPct    : REAL ｜ 两法差值报警阈值（百分点），建议 10.0
// [OUT  ] rSohCapacity    : REAL ｜ 容量法 SOH（%），无效时为 0
// [OUT  ] rSohResistance  : REAL ｜ 内阻法 SOH（%），无效时为 0
// [OUT  ] rSohUsed        : REAL ｜ 对外 SOH（%），取有效值中的小者
// [OUT  ] nConfidence     : INT  ｜ 0 无结论 1 单准则 2 双准则一致
// [OUT  ] bSuspect        : BOOL ｜ 双准则冲突，需复检
// [OUT  ] bValid          : BOOL ｜ 至少一条准则可用
// 调用示例 / usage: nRc := FC_DL_BessClusterSohEstimate(rRatedAh := 280.0,
//     rMeasuredAh := 246.0, bCapacityValid := bDeepDone,
//     rRatedMilliOhm := 0.55, rMeasuredMilliOhm := 0.68,
//     bResistanceValid := bIrDone, rConflictPct := 10.0,
//     rSohCapacity => rSc, rSohResistance => rSr, rSohUsed => rSoh,
//     nConfidence => nConf, bSuspect => bSus, bValid => bOk);
//   IF bSus THEN 报"容量与内阻结论冲突，安排复检" END_IF
// 扫描周期 / scan:   纯函数；按日/按次计算，不必每周期调用
// 运行环境 / env:   IEC 61131-3 标准 ST；实数四则与比较，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_BessClusterSohEstimate : INT
VAR_INPUT
    rRatedAh          : REAL;
    rMeasuredAh       : REAL;
    bCapacityValid    : BOOL;
    rRatedMilliOhm    : REAL;
    rMeasuredMilliOhm : REAL;
    bResistanceValid  : BOOL;
    rConflictPct      : REAL;
END_VAR
VAR_OUTPUT
    rSohCapacity   : REAL;
    rSohResistance : REAL;
    rSohUsed       : REAL;
    nConfidence    : INT;
    bSuspect       : BOOL;
    bValid         : BOOL;
END_VAR
VAR
    bCapOk : BOOL;
    bIrOk  : BOOL;
    rCap   : REAL;
    rIr    : REAL;
END_VAR

FC_DL_BessClusterSohEstimate := 0;
rSohCapacity := 0.0;
rSohResistance := 0.0;
rSohUsed := 0.0;
nConfidence := 0;
bSuspect := FALSE;
bValid := FALSE;

bCapOk := bCapacityValid AND (rRatedAh > 0.0) AND (rMeasuredAh > 0.0);
bIrOk := bResistanceValid AND (rRatedMilliOhm > 0.0) AND (rMeasuredMilliOhm > 0.0);

(* 1) 容量法：实测 / 额定 *)
IF bCapOk THEN
    rCap := rMeasuredAh / rRatedAh * 100.0;
    IF rCap > 120.0 THEN
        rCap := 120.0;
    END_IF
    rSohCapacity := rCap;
END_IF

(* 2) 内阻法：内阻涨则 SOH 降，故取额定/实测（不是反过来） *)
IF bIrOk THEN
    rIr := rRatedMilliOhm / rMeasuredMilliOhm * 100.0;
    IF rIr > 120.0 THEN
        rIr := 120.0;
    END_IF
    rSohResistance := rIr;
END_IF

(* 3) 取小值：保守口径，避免把老化电池判成健康 *)
IF bCapOk AND bIrOk THEN
    IF rSohCapacity <= rSohResistance THEN
        rSohUsed := rSohCapacity;
    ELSE
        rSohUsed := rSohResistance;
    END_IF
    nConfidence := 2;
    IF ABS(rSohCapacity - rSohResistance) > rConflictPct THEN
        bSuspect := TRUE;
        nConfidence := 1;                  (* 冲突时降为单准则可信 *)
    END_IF
ELSIF bCapOk THEN
    rSohUsed := rSohCapacity;
    nConfidence := 1;
ELSIF bIrOk THEN
    rSohUsed := rSohResistance;
    nConfidence := 1;
ELSE
    FC_DL_BessClusterSohEstimate := 2;
    RETURN;
END_IF

IF rSohUsed < 0.0 THEN
    rSohUsed := 0.0;
END_IF

bValid := TRUE;

END_FUNCTION
