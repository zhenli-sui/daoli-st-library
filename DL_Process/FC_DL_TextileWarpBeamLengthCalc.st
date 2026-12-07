(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileWarpBeamLengthCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·纺织（整经）
 * 功能 (Function)       : 整经轴可卷绕经纱长度与每轴头份核算。卷绕体积按空心圆柱
 *                         V = π(D² − d²)·W/4 计，除以每层纱线厚度即得长度；头份按总经根数
 *                         均分到各轴，余数并入首轴（整经工艺惯例）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据整经工序卷绕密度与头份分配惯例
 *                         （GB/T 5324 色织牛仔布用纱、棉织手册整经章节）；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用实数与整数运算。
 * 接口约定 (Contract)   : 直径与层厚单位 mm，输出长度 m；头份为整数根。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rFlangeDiaMm : REAL ｜ 经轴边盘直径 mm
// [IN   ] rCoreDiaMm   : REAL ｜ 轴芯直径 mm
// [IN   ] rLayerThkMm  : REAL ｜ 每层纱线厚度 mm
// [IN   ] rBeamWidthMm : REAL ｜ 经轴卷绕宽度（幅宽）mm
// [IN   ] nTotalEnds    : DINT ｜ 总经根数
// [IN   ] nBeams        : DINT ｜ 经轴只数
// [OUT  ] rLenM        : REAL ｜ 单轴可卷长度 m
// [OUT  ] rVolumeL     : REAL ｜ 卷绕体积 L
// [OUT  ] nEndsFirst    : DINT ｜ 首轴头份（含余数）
// [OUT  ] nEndsOther    : DINT ｜ 其余轴头份
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 单轴长度 m    : REAL
// 计算口径 / formula: A=π(D²−d²)/4；L=A/δ/1000；V=A·W/1e6（L）
// 调用示例 / usage:
//   rL := FC_DL_TextileWarpBeamLengthCalc(rFlangeDiaMm := 800.0, rCoreDiaMm := 260.0,
//   rLayerThkMm := 0.42, rBeamWidthMm := 1800.0, nTotalEnds := 7200, nBeams := 8,
//   rLenM => rLen,
//   rVolumeL => rVol, nEndsFirst => nE1, nEndsOther => nE2, bBad => bB);
// 扫描周期 / scan:  事件触发（换轴时调用一次），非周期
// 运行环境 / env:   IEC 61131-3 标准 ST；π 取 3.14159265 常量
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TextileWarpBeamLengthCalc : REAL
VAR_INPUT
    rFlangeDiaMm : REAL;   // 边盘直径 [mm] / Flange diameter [mm]
    rCoreDiaMm   : REAL;   // 轴芯直径 [mm] / Core diameter [mm]
    rLayerThkMm  : REAL;   // 每层厚度 [mm] / Layer thickness [mm]
    rBeamWidthMm : REAL;   // 卷绕宽度 [mm] / Winding width [mm]
    nTotalEnds   : DINT;   // 总经根数 [ends] / Total ends [ends]
    nBeams       : DINT;   // 轴数 [pcs] / Number of beams [pcs]
END_VAR
VAR_OUTPUT
    rLenM        : REAL;   // 单轴长度 [m] / Length per beam [m]
    rVolumeL     : REAL;   // 卷绕体积 [L] / Wound volume [L]
    nEndsFirst   : DINT;   // 首轴头份 [ends] / Ends on first beam [ends]
    nEndsOther   : DINT;   // 其余轴头份 [ends] / Ends on other beams [ends]
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rVolMm3  : REAL;       // 卷绕体积 mm³ / Wound volume in mm³
    nBase    : DINT;       // 均分头份 / Base ends per beam
    nRest    : DINT;       // 余数 / Remainder
END_VAR
VAR CONSTANT
    DL_PI  : REAL := 3.14159265;   // 圆周率 [-] / Pi
    DL_EPS : REAL := 1.0E-9;       // 正定闸 [-] / Positivity gate
    DL_BIG : REAL := 1.0E12;       // 非有限值闸 [-] / Finiteness gate
END_VAR

FC_DL_TextileWarpBeamLengthCalc := 0.0;
rLenM := 0.0;
rVolumeL := 0.0;
nEndsFirst := 0;
nEndsOther := 0;
bBad := FALSE;

IF NOT (rFlangeDiaMm > -DL_BIG AND rFlangeDiaMm < DL_BIG)
   OR NOT (rCoreDiaMm > -DL_BIG AND rCoreDiaMm < DL_BIG)
   OR NOT (rLayerThkMm > -DL_BIG AND rLayerThkMm < DL_BIG)
   OR NOT (rBeamWidthMm > -DL_BIG AND rBeamWidthMm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 几何合理性：边盘必须大于轴芯，层厚必须为正，否则体积公式给出负值或发散
IF (rFlangeDiaMm <= rCoreDiaMm) OR (rCoreDiaMm <= 0.0) OR (rLayerThkMm <= DL_EPS)
   OR (rBeamWidthMm <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nTotalEnds <= 0) OR (nBeams <= 0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF nBeams > nTotalEnds THEN
    // 轴数多于根数意味着每轴不足一根，工艺上不成立
    bBad := TRUE;
    RETURN;
END_IF;

// 卷绕体积 = 环形截面积 × 卷绕宽度；环形截面积与层厚无关，层厚只用于折算长度
rVolMm3 := DL_PI / 4.0 * (rFlangeDiaMm * rFlangeDiaMm - rCoreDiaMm * rCoreDiaMm) * rBeamWidthMm;
rVolumeL := rVolMm3 / 1000000.0;               // mm³ → L（1 L = 1e6 mm³）

// 长度 = 环形面积 / 层厚 = π(D²−d²)/(4δ)，单位 mm，再换 m
rLenM := (DL_PI / 4.0 * (rFlangeDiaMm * rFlangeDiaMm - rCoreDiaMm * rCoreDiaMm)) / rLayerThkMm / 1000.0;

nBase := nTotalEnds / nBeams;
nRest := nTotalEnds - nBase * nBeams;
nEndsOther := nBase;
nEndsFirst := nBase + nRest;

FC_DL_TextileWarpBeamLengthCalc := rLenM;
END_FUNCTION
