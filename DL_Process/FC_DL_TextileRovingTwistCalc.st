(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileRovingTwistCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织（粗纱加捻）
 * 功能 (Function)       : 粗纱捻度与捻系数核算。捻度 T(t/m) = 锭速(r/min) / 前罗拉出纱速度(m/min)，
 *                         单位换算后即 rev/m；捻系数按特数制 αt = T × √Tt，用于跨线密度比较
 *                         捻度是否合适（同品种捻系数应稳定，捻度本身随线密度变化）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据棉纺手册粗纱捻系数 60~110（特数制）惯例
 *                         与 GB/T 2543.1 捻度测定方法；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；SQRT 为标准函数。
 * 接口约定 (Contract)   : 锭速 r/min；出纱速度 m/min；线密度 tex；捻度 t/m。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSpindleRpm : REAL ｜ 锭子转速 r/min
// [IN   ] rDelivMpm   : REAL ｜ 前罗拉出纱速度 m/min
// [IN   ] rOutTex     : REAL ｜ 粗纱线密度 tex
// [IN   ] rTargetTpm  : REAL ｜ 目标捻度 t/m
// [IN   ] rTolPct     : REAL ｜ 捻度允许偏差 %
// [OUT  ] rTwistTpm   : REAL ｜ 实测捻度 t/m
// [OUT  ] rTwistFactor: REAL ｜ 特数制捻系数
// [OUT  ] rDevPct     : REAL ｜ 捻度偏差 %
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 预警 2 报警
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] nLevel      : INT
// 计算口径 / formula: T = rpm / v(m/min)；αt = T * SQRT(tex)
// 调用示例 / usage:
//   nLv := FC_DL_TextileRovingTwistCalc(rSpindleRpm := 900.0, rDelivMpm := 18.0,
//   rOutTex := 500.0, rTargetTpm := 48.0, rTolPct := 5.0, rTwistTpm => rT,
//   rTwistFactor => rA, rDevPct => rD, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  100 ms 周期；纯代数
// 运行环境 / env:   IEC 61131-3 标准 ST；SQRT 入参已做正定保护
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileRovingTwistCalc : INT
VAR_INPUT
    rSpindleRpm  : REAL;   // 锭速 [r/min] / Spindle speed [r/min]
    rDelivMpm    : REAL;   // 出纱速度 [m/min] / Delivery speed [m/min]
    rOutTex      : REAL;   // 线密度 [tex] / Linear density [tex]
    rTargetTpm   : REAL;   // 目标捻度 [t/m] / Target twist [t/m]
    rTolPct      : REAL;   // 允许偏差 [%] / Allowed deviation [%]
END_VAR
VAR_OUTPUT
    rTwistTpm    : REAL;   // 实测捻度 [t/m] / Measured twist [t/m]
    rTwistFactor : REAL;   // 捻系数 [-] / Twist factor [-]
    rDevPct      : REAL;   // 捻度偏差 [%] / Twist deviation [%]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDev  : REAL;          // 偏差绝对值 [%] / Absolute deviation [%]
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 1.0E-9;   // 分母零闸 [-] / Division-zero gate [-]
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate [-]
END_VAR

FC_DL_TextileRovingTwistCalc := 0;
rTwistTpm := 0.0;
rTwistFactor := 0.0;
rDevPct := 0.0;
nLevel := 0;
bBad := FALSE;

IF NOT (rSpindleRpm > -DL_BIG AND rSpindleRpm < DL_BIG)
   OR NOT (rDelivMpm > -DL_BIG AND rDelivMpm < DL_BIG)
   OR NOT (rOutTex > -DL_BIG AND rOutTex < DL_BIG)
   OR NOT (rTargetTpm > -DL_BIG AND rTargetTpm < DL_BIG)
   OR NOT (rTolPct > -DL_BIG AND rTolPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF (rSpindleRpm <= 0.0) OR (rDelivMpm <= DL_EPS) OR (rOutTex <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rTargetTpm <= 0.0) OR (rTolPct <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rTwistTpm := rSpindleRpm / rDelivMpm;            // (r/min)/(m/min) = rev/m = t/m
rTwistFactor := rTwistTpm * SQRT(rOutTex);       // 特数制捻系数

// 捻度上限保护：锭速与出纱速度关系失常时捻度会发散，钳到 1000 t/m 并报警
IF rTwistTpm > 1000.0 THEN
    rTwistTpm := 1000.0;
    nLevel := 2;
END_IF;

rDevPct := (rTwistTpm - rTargetTpm) / rTargetTpm * 100.0;
rDev := rDevPct;
IF rDev < 0.0 THEN
    rDev := -rDev;
END_IF;

IF nLevel < 2 THEN
    IF rDev >= 2.0 * rTolPct THEN
        nLevel := 2;
    ELSIF rDev >= rTolPct THEN
        nLevel := 1;
    ELSE
        nLevel := 0;
    END_IF;
END_IF;

FC_DL_TextileRovingTwistCalc := nLevel;
END_FUNCTION
