(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BessAvailableEnergy
 * 类型 (Type)           : FC（储能：可用能量估算，含运行窗口、SOH 与温度修正）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·储能
 * 功能 (Function)       : "还有多少电可放"不是 额定容量 × SOC，而是四个折扣连乘：
 *                         ① 只允许在 [运行下限, 运行上限] 之间放电，SOC 再高也不
 *                         等于可用；② SOH 衰减（老化后同样 SOC 对应的电量更少）；
 *                         ③ 温度修正（低温下可放出的电量显著少于标称，这是现场
 *                         "冬天总比计划少放两成"的主因）；④ SOC 低于下限时可用
 *                         为 0 而不是负数。四项分开输出，便于运营侧看清"少的那部分
 *                         是被窗口卡的、被老化吃掉的还是被温度吃掉的"。
 *                         现场价值：报量可比、可解释，不再拿 SOC 当电量对外承诺。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 36276 可用能量定义、
 *                         GB/T 34131 储能电站能量管理与温度对可用容量影响的
 *                         工程修正惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rTempCoeffPerK 为每偏离参考温度 1K 的相对修正量，
 *                         典型 −0.006（每度损失 0.6%）；温度系数结果钳在 0.70~1.05，
 *                         避免极端温度把可用能量算成负数或超过额定。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSoc         : REAL ｜ 当前 SOC（%）
// [IN   ] rSocMinOp    : REAL ｜ 运行下限（%），建议 5.0
// [IN   ] rSocMaxOp    : REAL ｜ 运行上限（%），建议 95.0
// [IN   ] rRatedKwh    : REAL ｜ 额定能量（kWh）
// [IN   ] rSohPct      : REAL ｜ 健康度（%），无数据时传 100
// [IN   ] rTempAvg     : REAL ｜ 平均单体温度（℃）
// [IN   ] rTempRef     : REAL ｜ 参考温度（℃），建议 25.0
// [IN   ] rTempCoeffPerK : REAL ｜ 温度修正系数（每 K），建议 −0.006
// [OUT  ] rAvailKwh    : REAL ｜ 可用能量（kWh）
// [OUT  ] rWindowFactor: REAL ｜ 窗口系数（SOC 在窗口内的占比）
// [OUT  ] rSohFactor   : REAL ｜ SOH 系数
// [OUT  ] rTempFactor  : REAL ｜ 温度系数
// [OUT  ] bEmpty       : BOOL ｜ 已到运行下限，可用为 0
// [OUT  ] bValid       : BOOL ｜ 参数合法
// 调用示例 / usage: nRc := FC_DL_BessAvailableEnergy(rSoc := rSoc,
//     rSocMinOp := 5.0, rSocMaxOp := 95.0, rRatedKwh := 1000.0,
//     rSohPct := 92.0, rTempAvg := 12.0, rTempRef := 25.0,
//     rTempCoeffPerK := -0.006, rAvailKwh => rAvail, rWindowFactor => rFw,
//     rSohFactor => rFs, rTempFactor => rFt, bEmpty => bEmp, bValid => bOk);
//   报量对外统一用它，不要直接报 SOC × 额定
// 扫描周期 / scan:   纯函数；随调度/报量周期调用（1s 或更慢）
// 运行环境 / env:   IEC 61131-3 标准 ST；实数四则，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_BessAvailableEnergy : INT
VAR_INPUT
    rSoc           : REAL;
    rSocMinOp      : REAL;
    rSocMaxOp      : REAL;
    rRatedKwh      : REAL;
    rSohPct        : REAL;
    rTempAvg       : REAL;
    rTempRef       : REAL;
    rTempCoeffPerK : REAL;
END_VAR
VAR_OUTPUT
    rAvailKwh     : REAL;
    rWindowFactor : REAL;
    rSohFactor    : REAL;
    rTempFactor   : REAL;
    bEmpty        : BOOL;
    bValid        : BOOL;
END_VAR
VAR
    rSpan : REAL;
    rSocUse : REAL;
END_VAR

FC_DL_BessAvailableEnergy := 0;
rAvailKwh := 0.0;
rWindowFactor := 0.0;
rSohFactor := 1.0;
rTempFactor := 1.0;
bEmpty := FALSE;
bValid := FALSE;

IF (rRatedKwh <= 0.0) OR (rSocMaxOp <= rSocMinOp) THEN
    FC_DL_BessAvailableEnergy := 1;
    RETURN;
END_IF

(* 1) 窗口系数：SOC 超过上限不再增加可用（不是"越多越好"），低于下限为 0 *)
rSpan := rSocMaxOp - rSocMinOp;
rSocUse := rSoc;
IF rSocUse > rSocMaxOp THEN
    rSocUse := rSocMaxOp;
END_IF
IF rSocUse <= rSocMinOp THEN
    rWindowFactor := 0.0;
    bEmpty := TRUE;
ELSE
    rWindowFactor := (rSocUse - rSocMinOp) / rSpan;
END_IF

(* 2) SOH 系数：无数据按 100 处理，但不允许 >100 放大容量 *)
IF rSohPct <= 0.0 THEN
    rSohFactor := 1.0;
ELSIF rSohPct > 100.0 THEN
    rSohFactor := 1.0;
ELSE
    rSohFactor := rSohPct / 100.0;
END_IF

(* 3) 温度系数：低温减、高温略增，钳在 0.70~1.05 *)
rTempFactor := 1.0 + rTempCoeffPerK * (rTempAvg - rTempRef);
IF rTempFactor > 1.05 THEN
    rTempFactor := 1.05;
END_IF
IF rTempFactor < 0.70 THEN
    rTempFactor := 0.70;
END_IF

(* 4) 连乘；任一项为 0 直接为 0，不做"至少给一点"的粉饰 *)
rAvailKwh := rRatedKwh * rWindowFactor * rSohFactor * rTempFactor;
IF rAvailKwh < 0.0 THEN
    rAvailKwh := 0.0;
END_IF

bValid := TRUE;

END_FUNCTION
