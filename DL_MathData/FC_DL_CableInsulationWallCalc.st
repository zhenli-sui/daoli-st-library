(*
  FC_DL_CableInsulationWallCalc — 绝缘厚度由外径与导体直径反算，并联算最薄点比值判定
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：电线电缆·绞线/绕包/铠装/护套
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：绝缘外径 12.60 mm，导体直径 8.00 mm，最薄点实测 2.05 mm，最薄点下限比 0.90
                → 平均厚度 = (12.60 - 8.00)/2 = 2.30 mm
                → 最薄点比值 = 2.05 / 2.30 = 0.8913
                → 0.8913 < 0.90 → bThinOk = FALSE（判不合格）
  量纲说明：厚度为径向单边厚（mm），最薄点为同一截面径向最小值；比值无量纲
*)
FUNCTION FC_DL_CableInsulationWallCalc : REAL
VAR_INPUT
    fOuterDia   : REAL := 12.6;   // 绝缘线芯外径 [mm] / Insulated core outer diameter
    fCondDia    : REAL := 8.0;    // 导体直径 [mm] / Conductor diameter
    fMinPoint   : REAL := 2.05;   // 最薄点实测厚度 [mm] / Minimum point thickness
    fThinRatio  : REAL := 0.90;   // 最薄点下限比（相对平均厚度）[-] / Minimum ratio limit
END_VAR
VAR_OUTPUT
    fWallAvg    : REAL;           // 平均绝缘厚度 [mm] / Average wall thickness
    fRatioAct   : REAL;           // 最薄点实测比值 [-] / Actual minimum ratio
    bThinOk     : BOOL;           // 最薄点判定通过 [-] / Minimum point passed
    bValid      : BOOL;           // 结果有效 [-] / Result valid
    bFault      : BOOL;           // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;               // 故障累积位 [-] / Fault accumulator
    _fWall  : REAL;               // 平均厚度中间量 [mm] / Wall intermediate
    _fRatio : REAL;               // 比值中间量 [-] / Ratio intermediate
END_VAR
VAR CONSTANT
    CIW_HALF     : REAL := 2.0;   // 直径差折单边厚的除数 [-] / Diameter to wall divisor
    CIW_RATIO_MIN : REAL := 0.5;  // 最薄点下限比可置信下限 [-] / Ratio limit lower bound
    CIW_RATIO_MAX : REAL := 1.2;  // 最薄点下限比可置信上限 [-] / Ratio limit upper bound
    CIW_WALL_MAX : REAL := 50.0;  // 绝缘厚度可表上限 [mm] / Wall ceiling
    CIW_EPS      : REAL := 1.0E-6; // 实数容差 [-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fWallAvg := 0.0;                                     // 平均厚度出口安全初值 [mm] / Safe wall
fRatioAct := 0.0;                                    // 比值出口安全初值 [-] / Safe ratio
bThinOk := FALSE;                                    // 判定初始为不通过（安全侧） / Fail-safe initially
bValid := FALSE;                                     // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                     // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                    // 故障累积位清零 [-] / Clear accumulator
_fWall := 0.0;                                       // 中间量清零 [mm] / Clear wall
_fRatio := 0.0;                                      // 中间量清零 [-] / Clear ratio

(* 段 2：非有限闸 —— 四个实数入参（R19 第一集） *)
IF (fOuterDia <> fOuterDia) OR ((fOuterDia - fOuterDia) <> (fOuterDia - fOuterDia)) THEN
    _bFault := TRUE;                                 // 外径非有限 / Non-finite outer diameter
END_IF
IF (fCondDia <> fCondDia) OR ((fCondDia - fCondDia) <> (fCondDia - fCondDia)) THEN
    _bFault := TRUE;                                 // 导体直径非有限 / Non-finite conductor diameter
END_IF
IF (fMinPoint <> fMinPoint) OR ((fMinPoint - fMinPoint) <> (fMinPoint - fMinPoint)) THEN
    _bFault := TRUE;                                 // 最薄点非有限 / Non-finite minimum point
END_IF
IF (fThinRatio <> fThinRatio) OR ((fThinRatio - fThinRatio) <> (fThinRatio - fThinRatio)) THEN
    _bFault := TRUE;                                 // 下限比非有限 / Non-finite ratio limit
END_IF

(* 段 3：域闸 —— 几何自洽（外径须大于导体直径）、厚度与比值区间 *)
IF (fCondDia <= CIW_EPS) THEN
    _bFault := TRUE;                                 // 导体直径非正 / Non-positive conductor diameter
END_IF
IF (fOuterDia <= fCondDia) THEN
    _bFault := TRUE;                                 // 外径不大于导体直径，厚度反算为负 / Outer not greater than conductor
END_IF
IF ((fOuterDia - fCondDia) / CIW_HALF > CIW_WALL_MAX) THEN
    _bFault := TRUE;                                 // 厚度超可表上限 / Wall beyond ceiling
END_IF
IF (fMinPoint < 0.0) THEN
    _bFault := TRUE;                                 // 最薄点为负 / Negative minimum point
END_IF
IF (fThinRatio < CIW_RATIO_MIN) OR (fThinRatio > CIW_RATIO_MAX) THEN
    _bFault := TRUE;                                 // 下限比越域 / Ratio limit out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fWall := (fOuterDia - fCondDia) / CIW_HALF;                             // 平均厚度 [mm] / Average wall
    IF _fWall > CIW_EPS THEN
        _fRatio := fMinPoint / _fWall;                                       // 最薄点比值 [-] / Minimum ratio
    ELSE
        _bFault := TRUE;                                                     // 厚度近零，比值除式失效 / Zero wall
    END_IF
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fWall <> _fWall) OR ((_fWall - _fWall) <> (_fWall - _fWall)) THEN
    _bFault := TRUE;                                 // 厚度非有限 / Non-finite wall
END_IF
IF (_fRatio <> _fRatio) OR ((_fRatio - _fRatio) <> (_fRatio - _fRatio)) THEN
    _bFault := TRUE;                                 // 比值非有限 / Non-finite ratio
END_IF

(* 段 5：统一出口闸（唯一裁决点；判定与出口同源于比值，R19/R22/R24） *)
IF _bFault THEN
    fWallAvg := 0.0;                                 // 安全侧：厚度改写字面量 / Safe literal
    fRatioAct := 0.0;                                // 安全侧：比值改写字面量 / Safe literal
    bThinOk := FALSE;                                // 安全侧：判定置不合格 / Fail-safe
    bValid := FALSE;                                 // 无效 / Invalid
ELSE
    fWallAvg := _fWall;                              // 平均厚度出口 [mm] / Wall outlet
    fRatioAct := _fRatio;                            // 最薄点比值出口 [-] / Ratio outlet
    bThinOk := _fRatio >= fThinRatio;                // 最薄点判定（与出口同源） / Minimum judgement
    bValid := TRUE;                                  // 有效 / Valid
END_IF
bFault := _bFault;                                   // 故障标志镜像 / Fault mirror
FC_DL_CableInsulationWallCalc := fWallAvg;           // 返回值取平均厚度 / Return average wall
END_FUNCTION
