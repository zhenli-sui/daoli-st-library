(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvCellFillFactorCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏（电池片测试 / IV 分档）
 * 功能 (Function)       : 填充因子（FF）、转换效率与"理想-实测差额"分解。FF 是
 *                         IV 曲线形状的单一数字，但现场真正想知道的不是 FF 是多少，
 *                         而是"FF 掉了 2 个点，是串联电阻还是并联电阻的锅"。
 *                         所以本件在给出 FF 的同时，用单二极管近似算一个理想 FF0
 *                         （只与开路电压有关），再把实测与理想的差额按两个因子
 *                         归因：串联电阻因子 (1 − Isc×Rs/Voc) 与并联电阻因子
 *                         (1 − Voc/(Isc×Rsh))。
 *                         这一步的价值在于：串阻损失随电流线性、并联损失随电压线性，
 *                         两者在 FF 上的表现很像，但处置完全相反（一个是栅线/接触
 *                         问题，一个是边缘漏电/结质量问题）。只报 FF 数值会让产线
 *                         在错误的方向上排查几天。
 *                         FF0 的经验式依赖归一化电压 voc = Voc/(n·Vt)，n 取 1、
 *                         Vt 取 25.85 mV（25°C），这是工程近似而非精确解，所以
 *                         输出的是"归因比例"而不是绝对物理量，且只在 Voc 合理
 *                         区间内有效。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《晶体硅太阳电池制造技术》
 *                         IV 特性与串联/并联电阻章、IEC 60904-1 与 IEC 60904-3
 *                         光谱条件；FF0 经验式与双因子归因为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；用 LN 标准内建。
 * 接口约定 (Contract)   : 电压 V，电流 A，功率 W，面积 cm²，辐照 W/m²，电阻 Ω。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rVocV        : REAL ｜ 开路电压 V
// [IN   ] rIscA        : REAL ｜ 短路电流 A
// [IN   ] rPmaxW       : REAL ｜ 最大功率 W
// [IN   ] rAreaCm2     : REAL ｜ 电池片面积 cm²
// [IN   ] rIrradWm2    : REAL ｜ 测试辐照度 W/m²（标准 1000）
// [IN   ] rRsOhm       : REAL ｜ 串联电阻 Ω
// [IN   ] rRshOhm      : REAL ｜ 并联电阻 Ω
// [IN   ] rTargetFF    : REAL ｜ 目标填充因子 %
// [OUT  ] rFFPct       : REAL ｜ 实测填充因子 %
// [OUT  ] rFF0Pct      : REAL ｜ 理想填充因子 %
// [OUT  ] rRsLossPct   : REAL ｜ 串联电阻损失 %
// [OUT  ] rRshLossPct  : REAL ｜ 并联电阻损失 %
// [OUT  ] rEffPct      : REAL ｜ 转换效率 %
// [OUT  ] nLevel       : INT  ｜ 0 达标 1 边缘 2 不达标或入参非法
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 填充因子 %   : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   FF % = Pmax/(Voc×Isc)×100；效率 % = Pmax/(面积×辐照)×100
//   voc = Voc/0.02585；FF0 = (voc − ln(voc + 0.72))/(voc + 1)
//   串阻损失 % = Isc×Rs/Voc×100；并阻损失 % = Voc/(Isc×Rsh)×100
// 调用示例 / usage:
//   rF := FC_DL_PvCellFillFactorCalc(rVocV := 0.690, rIscA := 13.6, rPmaxW := 7.45,
//           rAreaCm2 := 238.0, rIrradWm2 := 1000.0, rRsOhm := 0.0022, rRshOhm := 400.0,
//           rTargetFF := 79.5, rFFPct => rFf, rFF0Pct => rF0, rRsLossPct => rRl,
//           rRshLossPct => rSl, rEffPct => rEf, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每片/每批 IV 测试后；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  LN 为标准内建；Vt 取 25°C 值，测试温度偏离需外部修正
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvCellFillFactorCalc : REAL
VAR_INPUT
    rVocV     : REAL;   // 开路电压 [V] / Open circuit voltage [V]
    rIscA     : REAL;   // 短路电流 [A] / Short circuit current [A]
    rPmaxW    : REAL;   // 最大功率 [W] / Max power [W]
    rAreaCm2  : REAL;   // 面积 [cm2] / Cell area [cm2]
    rIrradWm2 : REAL;   // 辐照度 [W/m2] / Irradiance [W/m2]
    rRsOhm    : REAL;   // 串阻 [ohm] / Series resistance [ohm]
    rRshOhm   : REAL;   // 并阻 [ohm] / Shunt resistance [ohm]
    rTargetFF : REAL;   // 目标 FF [%] / Target FF [%]
END_VAR
VAR_OUTPUT
    rFFPct      : REAL;   // 实测 FF [%] / Measured FF [%]
    rFF0Pct     : REAL;   // 理想 FF [%] / Ideal FF [%]
    rRsLossPct  : REAL;   // 串阻损失 [%] / Series loss [%]
    rRshLossPct : REAL;   // 并阻损失 [%] / Shunt loss [%]
    rEffPct     : REAL;   // 效率 [%] / Efficiency [%]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 非法 / Bad
END_VAR
VAR
    rVocN : REAL;   // 归一化电压 [-] / Normalized voltage
    rDen  : REAL;   // 分母 [-] / Denominator
    rPout : REAL;   // 输出功率密度 [W/m2] / Power density [W/m2]
    rDev  : REAL;   // FF 偏差 [%] / FF deviation [%]
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS  : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_VT   : REAL := 0.02585;  // 热电压 25C [V] / Thermal voltage at 25C [V]
    DL_TOL  : REAL := 1.0;      // FF 容差 [%] / FF tolerance [%]
END_VAR

// 段 1｜预置
FC_DL_PvCellFillFactorCalc := -1.0;
rFFPct := 0.0;
rFF0Pct := 0.0;
rRsLossPct := 0.0;
rRshLossPct := 0.0;
rEffPct := 0.0;
nLevel := 0;
bBad := FALSE;
rVocN := 0.0;
rDen := 0.0;
rPout := 0.0;
rDev := 0.0;

// 段 2｜非有限拦截
IF NOT (rVocV > -DL_BIG AND rVocV < DL_BIG)
   OR NOT (rIscA > -DL_BIG AND rIscA < DL_BIG)
   OR NOT (rPmaxW > -DL_BIG AND rPmaxW < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rAreaCm2 > -DL_BIG AND rAreaCm2 < DL_BIG)
   OR NOT (rIrradWm2 > -DL_BIG AND rIrradWm2 < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rRsOhm > -DL_BIG AND rRsOhm < DL_BIG)
   OR NOT (rRshOhm > -DL_BIG AND rRshOhm < DL_BIG)
   OR NOT (rTargetFF > -DL_BIG AND rTargetFF < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸（Voc/Isc/Pmax 必须正；Rs 可为零但不可负）
IF (rVocV <= DL_EPS) OR (rIscA <= DL_EPS) OR (rPmaxW <= 0.0) THEN
    bBad := TRUE;   // 探针未接或暗测，FF 无定义
    nLevel := 2;
    RETURN;
END_IF;
IF (rAreaCm2 <= DL_EPS) OR (rIrradWm2 <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rRsOhm < 0.0) OR (rRshOhm <= DL_EPS) THEN
    bBad := TRUE;   // 负串阻不物理；并阻为零即短路
    nLevel := 2;
    RETURN;
END_IF;
IF rPmaxW > (rVocV * rIscA) THEN
    bBad := TRUE;   // Pmax 超过 Voc×Isc，FF 会大于 100%，测量链错
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜实测 FF 与效率
rFFPct := rPmaxW / (rVocV * rIscA) * 100.0;
rPout := rPmaxW / (rAreaCm2 * 1.0E-4);
rEffPct := rPout / rIrradWm2 * 100.0;

// 段 5｜理想 FF0（单二极管经验式，voc 归一化）
rVocN := rVocV / DL_VT;
rDen := rVocN + 1.0;
IF rDen <= DL_EPS THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
rFF0Pct := (rVocN - LN(rVocN + 0.72)) / rDen * 100.0;
IF (rFF0Pct <= 0.0) OR (rFF0Pct > 100.0) THEN
    bBad := TRUE;   // Voc 越出近似式适用区
    nLevel := 2;
    RETURN;
END_IF;

// 段 6｜损失归因（串阻随电流、并阻随电压，二者乘积近似总损失）
rRsLossPct := rIscA * rRsOhm / rVocV * 100.0;
rRshLossPct := rVocV / (rIscA * rRshOhm) * 100.0;
IF rRsLossPct > 100.0 THEN
    rRsLossPct := 100.0;   // 串阻已致无输出
END_IF;
IF rRshLossPct > 100.0 THEN
    rRshLossPct := 100.0;
END_IF;

// 段 7｜达标判定
rDev := rFFPct - rTargetFF;
IF rDev < -DL_TOL THEN
    nLevel := 2;
ELSIF rDev < 0.0 THEN
    nLevel := 1;
END_IF;

FC_DL_PvCellFillFactorCalc := rFFPct;
END_FUNCTION
