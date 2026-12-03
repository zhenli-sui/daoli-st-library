(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindStartStopDamageCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       :
 *   启停机次数折算的疲劳损伤（Miner 线性累积 + 焊接钢结构 S-N 斜率 3）。风电塔筒与
 *   基础焊缝的许用循环数按 N=N_ref·(dSigma_ref/dSigma)^m 反算，每启停一次累积 1/N。
 *   意义在于：偏远场站一天启停十几次，看着是「控制策略激进」，实际在按年吃掉寿命。
 *   累计损伤由调用方保存（本件无内部状态），到 1.0 即寿命耗尽。

 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61400-1:2019（载荷工况与湍流等级）、IEC 61400-12-1:2017（功率曲线与空气密度归一化）、GB/T 18451.2 风力发电机组功率特性、DNV-ST-0126 支撑结构疲劳、《风力发电机组设计与制造》气动与传动章、《风电场工程技术手册》尾流与限电章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯实数与整数运算，
 *                         零厂商私有库；不做通信收发，只做机组级工艺量计算
 * 接口约定 (Contract)   : 所有工程量用 REAL，单位写在参数注释里；风速 m/s、功率 kW、
 *                         温度 degC、时间 s。输出越界一律钳位并置标志，不向上抛异常
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   N_allow = N_ref · (dSigma_ref / dSigma)^m，m=3（DNV 焊接节点 D 曲线斜率）
//   damage_per_cycle = 1 / N_allow；D_total = D_prev + damage_per_cycle
//   寿命占用 = D_total × 100%；D_total >= 1 判耗尽
// 调用示例 / usage:
//   rD := FC_DL_WindStartStopDamageCalc(rStressRangeMpa := 60.0, rRefStressMpa := 40.0,
//         rRefCycles := 2000000.0, rSlopeM := 3.0, rAccumDamage := 0.35,
//         rDamagePerCycle => rDc, rDamageTotal => rDt, rLifeUsedPct => rPct,
//         bExhausted => bEx);
// 扫描周期 / 100 ms（机组主控任务；10 min 统计窗由调用方累加）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_WindStartStopDamageCalc : REAL
VAR_INPUT
    rStressRangeMpa : REAL;   // 本次启停应力幅 [MPa] / stress range
    rRefStressMpa   : REAL;   // S-N 曲线参考应力幅 [MPa] / reference stress
    rRefCycles      : REAL;   // 参考应力下许用循环数 [-] / reference cycles
    rSlopeM         : REAL;   // S-N 斜率 m [-] / slope
    rAccumDamage    : REAL;   // 已有累计损伤 [0..1] / accumulated damage
END_VAR
VAR_OUTPUT
    rDamagePerCycle : REAL;   // 单次损伤 [-] / damage per cycle
    rDamageTotal    : REAL;   // 累计损伤 [-] / total damage
    rLifeUsedPct    : REAL;   // 寿命占用 [%] / life used
    bExhausted      : BOOL;   // 耗尽 / exhausted
END_VAR
VAR CONSTANT
    DL_100 : REAL := 100.0;
END_VAR
VAR
    rN : REAL;   // 许用循环数
END_VAR

// 段 1｜预置
rDamagePerCycle := 0.0;
rDamageTotal := rAccumDamage;
rLifeUsedPct := rAccumDamage * DL_100;
bExhausted := FALSE;

// 段 2｜参数闸（应力为 0 时无损伤，直接返回）
IF (rStressRangeMpa <= 0.0) OR (rRefStressMpa <= 0.0) THEN
    RETURN;
END_IF;
IF (rRefCycles <= 0.0) OR (rSlopeM <= 0.0) THEN
    RETURN;
END_IF;

// 段 3｜许用循环数与单次损伤
rN := rRefCycles * EXPT(rRefStressMpa / rStressRangeMpa, rSlopeM);
IF rN < 1.0 THEN
    rN := 1.0;    // 单次即耗尽
END_IF;
rDamagePerCycle := 1.0 / rN;

// 段 4｜累积与判定
rDamageTotal := rAccumDamage + rDamagePerCycle;
rLifeUsedPct := rDamageTotal * DL_100;
IF rDamageTotal >= 1.0 THEN
    bExhausted := TRUE;
END_IF;
FC_DL_WindStartStopDamageCalc := rDamagePerCycle;
END_FUNCTION
