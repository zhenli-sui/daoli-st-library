(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintUVDoseCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·印刷（UV 固化）
 * 功能 (Function)       : UV 固化剂量核算。剂量 = 辐照度 × 曝光时间，曝光时间由灯管有效
 *                         长度与车速决定。剂量不足会导致墨层表干里不干（附着不良、气味大），
 *                         而辐照度够但车速快是常见根因，故必须算时间而不是只看功率。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 UV 固化剂量 150~400 mJ/cm²
 *                         （自由基体系）与剂量=辐照度×时间定义；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数运算。
 * 接口约定 (Contract)   : 辐照度 mW/cm²；灯长 m；车速 m/min；剂量 mJ/cm²。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rIrradMwm2  : REAL ｜ 辐照度 mW/cm²
// [IN   ] rLampLenM   : REAL ｜ 灯管有效长度 m
// [IN   ] rSpeedMpm   : REAL ｜ 车速 m/min
// [IN   ] rNeedDose   : REAL ｜ 需求剂量 mJ/cm²
// [IN   ] rLampHours  : REAL ｜ 灯管累计时长 h
// [OUT  ] rDwellS     : REAL ｜ 曝光时间 s
// [OUT  ] rDoseMjm2   : REAL ｜ 实际剂量 mJ/cm²
// [OUT  ] rDoseRatio  : REAL ｜ 实际/需求 比
// [OUT  ] nLevel      : INT  ｜ 0 充足 1 临界 2 不足 3 灯管老化
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 剂量 mJ/cm² : REAL
// 计算口径 / formula: t = L/v×60；dose = I(mW/cm²)×t(s) = mJ/cm²
// 调用示例 / usage:
//   rD := FC_DL_PrintUVDoseCalc(rIrradMwm2 := 320.0, rLampLenM := 0.30,
//   rSpeedMpm := 60.0, rNeedDose := 200.0, rLampHours := 1200.0, rDwellS => rT,
//   rDoseMjm2 => rD, rDoseRatio => rR, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  1 s 周期；纯代数
// 运行环境 / env:   IEC 61131-3 标准 ST；灯管寿命 2000 h 判老化（辐照度衰减未建模）
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintUVDoseCalc : REAL
VAR_INPUT
    rIrradMwm2  : REAL;   // 辐照度 [mW/cm2] / Irradiance [mW/cm2]
    rLampLenM   : REAL;   // 灯长 [m] / Lamp effective length [m]
    rSpeedMpm   : REAL;   // 车速 [m/min] / Line speed [m/min]
    rNeedDose   : REAL;   // 需求剂量 [mJ/cm2] / Required dose [mJ/cm2]
    rLampHours  : REAL;   // 灯管时长 [h] / Lamp hours [h]
END_VAR
VAR_OUTPUT
    rDwellS     : REAL;   // 曝光时间 [s] / Exposure time [s]
    rDoseMjm2   : REAL;   // 剂量 [mJ/cm2] / Dose [mJ/cm2]
    rDoseRatio  : REAL;   // 剂量比 [-] / Dose ratio [-]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 1.0E-9;      // 分母零闸 [-] / Division-zero gate
    DL_BIG : REAL := 1.0E12;      // 非有限值闸 [-] / Finiteness gate
    DL_LAMP_LIFE : REAL := 2000.0;   // 灯管寿命 [h] / Lamp life [h]
END_VAR

FC_DL_PrintUVDoseCalc := 0.0;
rDwellS := 0.0;
rDoseMjm2 := 0.0;
rDoseRatio := 0.0;
nLevel := 0;
bBad := FALSE;

IF NOT (rIrradMwm2 > -DL_BIG AND rIrradMwm2 < DL_BIG)
   OR NOT (rLampLenM > -DL_BIG AND rLampLenM < DL_BIG)
   OR NOT (rSpeedMpm > -DL_BIG AND rSpeedMpm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rIrradMwm2 <= 0.0) OR (rLampLenM <= 0.0) OR (rSpeedMpm <= DL_EPS) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rNeedDose <= 0.0) OR (rLampHours < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rDwellS := rLampLenM / rSpeedMpm * 60.0;    // m / (m/min) × 60 = s
rDoseMjm2 := rIrradMwm2 * rDwellS;          // mW/cm² × s = mJ/cm²
rDoseRatio := rDoseMjm2 / rNeedDose;

// 灯管老化优先：即使剂量算着够，老化灯管的短波输出衰减会使表层固化不良
IF rLampHours >= DL_LAMP_LIFE THEN
    nLevel := 3;
ELSIF rDoseRatio < 1.0 THEN
    nLevel := 2;
ELSIF rDoseRatio < 1.2 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PrintUVDoseCalc := rDoseMjm2;
END_FUNCTION
