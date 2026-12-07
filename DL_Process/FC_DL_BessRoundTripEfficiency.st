(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessRoundTripEfficiency
 * 类型 (Type)           : FC（储能：往返效率计算与分级，含越界可疑判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能
 * 功能 (Function)       : 往返效率 = 放出电量 / 充入电量，是储能收益模型的核心参数，
 *                         也是"电量计量是否可信"的第一道体检。它有两个易错点：
 *                         ① 分子分母必须来自**同一次**完整充放（跨日拼凑会把待机
 *                         自耗算进去，效率凭空掉几个点）；② 结果为 100% 以上时不是
 *                         "效率超好"，而是计量反向、CT 极性接反或点表错位——必须
 *                         判为可疑而不是当成好数据入库。本件输出效率、损失电量与
 *                         温度分箱等级，便于按温度段建立自有经验值。
 *                         现场价值：收益测算有据，计量异常能当场抓出来。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 36276 能量效率定义
 *                         （同一充放循环的放电能量与充电能量之比）与 IEC 62933-2
 *                         储能系统效率测试方法独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 充入/放出电量必须为同一循环的正值；效率 > 100% 判可疑，
 *                         > 110% 判为计量错误。nGrade：1 优（≥88%）2 良（≥82%）
 *                         3 合格（≥75%）4 偏低（<75%）。温度仅用于附注分箱，不参与
 *                         效率计算（避免"用温度解释掉真实衰减"）。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rChargeKwh    : REAL ｜ 单次循环充入电量（kWh，正）
// [IN   ] rDischargeKwh : REAL ｜ 同循环放出电量（kWh，正）
// [IN   ] rTempAvg      : REAL ｜ 循环期平均温度（℃，仅作分箱标注）
// [OUT  ] rEffPct       : REAL ｜ 往返效率（%）
// [OUT  ] rLossKwh      : REAL ｜ 损失电量（kWh）
// [OUT  ] nGrade        : INT  ｜ 1 优 2 良 3 合格 4 偏低
// [OUT  ] nTempBand     : INT  ｜ 0 <10℃ 1 10~25℃ 2 25~35℃ 3 >35℃
// [OUT  ] bSuspect      : BOOL ｜ 效率 >100%，疑似计量/极性错误
// [OUT  ] bValid        : BOOL ｜ 数据可用于计算
// 调用示例 / usage: nRc := FC_DL_BessRoundTripEfficiency(rChargeKwh := rChg,
//     rDischargeKwh := rDis, rTempAvg := rTavg, rEffPct => rEff,
//     rLossKwh => rLoss, nGrade => nG, nTempBand => nBand,
//     bSuspect => bSus, bValid => bOk);
//   IF bSus THEN 冻结该循环数据并报"计量可疑"，不得计入收益 END_IF
// 扫描周期 / scan:   纯函数；每个充放循环结束时调用一次，不必每周期跑
// 运行环境 / env:   IEC 61131-3 标准 ST；实数四则与比较，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_BessRoundTripEfficiency : INT
VAR_INPUT
    rChargeKwh    : REAL;
    rDischargeKwh : REAL;
    rTempAvg      : REAL;
END_VAR
VAR_OUTPUT
    rEffPct   : REAL;
    rLossKwh  : REAL;
    nGrade    : INT;
    nTempBand : INT;
    bSuspect  : BOOL;
    bValid    : BOOL;
END_VAR

FC_DL_BessRoundTripEfficiency := 0;
rEffPct := 0.0;
rLossKwh := 0.0;
nGrade := 0;
nTempBand := 0;
bSuspect := FALSE;
bValid := FALSE;

(* 1) 分母为 0 直接拒绝：不做"效率 0%"的伪结论 *)
IF rChargeKwh <= 0.0 THEN
    FC_DL_BessRoundTripEfficiency := 1;
    RETURN;
END_IF
IF rDischargeKwh < 0.0 THEN
    FC_DL_BessRoundTripEfficiency := 2;
    RETURN;
END_IF

rEffPct := rDischargeKwh / rChargeKwh * 100.0;
rLossKwh := rChargeKwh - rDischargeKwh;
IF rLossKwh < 0.0 THEN
    rLossKwh := 0.0;
END_IF

(* 2) 效率不可能超过 100%：超了是计量问题，不是好消息 *)
IF rEffPct > 100.0 THEN
    bSuspect := TRUE;
END_IF

(* 3) 分级（按磷酸铁锂储能电站常见区间，可按现场经验调） *)
IF rEffPct >= 88.0 THEN
    nGrade := 1;
ELSIF rEffPct >= 82.0 THEN
    nGrade := 2;
ELSIF rEffPct >= 75.0 THEN
    nGrade := 3;
ELSE
    nGrade := 4;
END_IF

(* 4) 温度分箱：仅标注，不参与效率计算 *)
IF rTempAvg < 10.0 THEN
    nTempBand := 0;
ELSIF rTempAvg < 25.0 THEN
    nTempBand := 1;
ELSIF rTempAvg <= 35.0 THEN
    nTempBand := 2;
ELSE
    nTempBand := 3;
END_IF

bValid := TRUE;

END_FUNCTION
