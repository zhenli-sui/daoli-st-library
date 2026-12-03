(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrintWebTensionDancerCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·印刷（卷筒纸张力）
 * 功能 (Function)       : 浮动辊（dancer）张力换算。摆辊受力平衡：纸带张力由两侧合力承担，
 *                         弹簧力 + 刚度×位移 除以 2cosθ 得单侧张力（摆辊两侧各一股纸带）。
 *                         忽略 cosθ 会在摆角 20° 时把张力低估 6%，张力控制整体偏松。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据卷筒纸印刷张力 100~400 N/全幅、
 *                         浮动辊静力平衡（2T·cosθ = F_spring + k·x）；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；COS 为标准函数。
 * 接口约定 (Contract)   : 力 N，刚度 N/mm，位移 mm，角度度；输出张力 N（单侧）。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSpringN     : REAL ｜ 弹簧预紧力 N
// [IN   ] rStiffNmm    : REAL ｜ 弹簧刚度 N/mm
// [IN   ] rDispMm      : REAL ｜ 摆辊位移 mm（正=张紧方向）
// [IN   ] rAngleDeg    : REAL ｜ 纸带与合力夹角 度
// [IN   ] rTargetN     : REAL ｜ 目标张力 N
// [IN   ] rTolPct      : REAL ｜ 允许偏差 %
// [OUT  ] rTensionN    : REAL ｜ 单侧张力 N
// [OUT  ] rDevPct      : REAL ｜ 偏差 %
// [OUT  ] rCosFactor   : REAL ｜ 角度因子
// [OUT  ] nLevel       : INT  ｜ 0 正常 1 预警 2 报警
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 张力 N       : REAL
// 计算口径 / formula: T = (F0 + k·x)/(2·cosθ)；θ 钳 5~85° 防 cos→0 发散
// 调用示例 / usage:
//   rT := FC_DL_PrintWebTensionDancerCalc(rSpringN := 120.0, rStiffNmm := 1.5,
//   rDispMm := 10.0, rAngleDeg := 15.0, rTargetN := 200.0, rTolPct := 10.0,
//   rTensionN => rT, rDevPct => rD, rCosFactor => rC, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  20 ms 周期；纯代数
// 运行环境 / env:   IEC 61131-3 标准 ST；角度转弧度用内置 COS（弧度入参）
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrintWebTensionDancerCalc : REAL
VAR_INPUT
    rSpringN     : REAL;   // 预紧力 [N] / Spring preload [N]
    rStiffNmm    : REAL;   // 刚度 [N/mm] / Spring stiffness [N/mm]
    rDispMm      : REAL;   // 位移 [mm] / Dancer displacement [mm]
    rAngleDeg    : REAL;   // 夹角 [deg] / Wrap angle [deg]
    rTargetN     : REAL;   // 目标张力 [N] / Target tension [N]
    rTolPct      : REAL;   // 允许偏差 [%] / Allowed deviation [%]
END_VAR
VAR_OUTPUT
    rTensionN    : REAL;   // 张力 [N] / Tension [N]
    rDevPct      : REAL;   // 偏差 [%] / Deviation [%]
    rCosFactor   : REAL;   // 角度因子 [-] / Angle factor [-]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rAngDeg : REAL;        // 钳位后角度 [deg] / Clamped angle [deg]
    rRad    : REAL;        // 弧度 [rad] / Radians
    rForceN : REAL;        // 合力 [N] / Total force [N]
    rAbs    : REAL;        // 偏差绝对值 [%] / Absolute deviation [%]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;    // 非有限值闸 [-] / Finiteness gate
    DL_PI  : REAL := 3.14159265;   // 圆周率 [-] / Pi
    DL_A_MIN : REAL := 5.0;     // 角度下限 [deg] / Angle lower bound
    DL_A_MAX : REAL := 85.0;    // 角度上限 [deg] / Angle upper bound
END_VAR

FC_DL_PrintWebTensionDancerCalc := 0.0;
rTensionN := 0.0;
rDevPct := 0.0;
rCosFactor := 0.0;
nLevel := 0;
bBad := FALSE;

IF NOT (rSpringN > -DL_BIG AND rSpringN < DL_BIG)
   OR NOT (rStiffNmm > -DL_BIG AND rStiffNmm < DL_BIG)
   OR NOT (rDispMm > -DL_BIG AND rDispMm < DL_BIG)
   OR NOT (rAngleDeg > -DL_BIG AND rAngleDeg < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rSpringN < 0.0) OR (rStiffNmm < 0.0) OR (rTargetN <= 0.0) OR (rTolPct <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 角度钳位：cos(0)=1 但 cos(90)=0 会让张力发散；实际摆角不会超出 5~85°
rAngDeg := rAngleDeg;
IF rAngDeg < DL_A_MIN THEN
    rAngDeg := DL_A_MIN;
ELSIF rAngDeg > DL_A_MAX THEN
    rAngDeg := DL_A_MAX;
END_IF;

rRad := rAngDeg * DL_PI / 180.0;
rCosFactor := COS(rRad);
IF rCosFactor < 0.05 THEN
    rCosFactor := 0.05;
END_IF;

rForceN := rSpringN + rStiffNmm * rDispMm;
rTensionN := rForceN / (2.0 * rCosFactor);

// 张力为负说明位移方向与受力方向相反，属安装或接线错
IF rTensionN < 0.0 THEN
    rTensionN := 0.0;
    bBad := TRUE;
    RETURN;
END_IF;

rDevPct := (rTensionN - rTargetN) / rTargetN * 100.0;
rAbs := rDevPct;
IF rAbs < 0.0 THEN
    rAbs := -rAbs;
END_IF;

IF rAbs >= 2.0 * rTolPct THEN
    nLevel := 2;
ELSIF rAbs >= rTolPct THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PrintWebTensionDancerCalc := rTensionN;
END_FUNCTION
