(*
  FC_DL_WeavingWeftDensityCalc — 纬密（根/10cm）由引纬率与卷取线速换算，并联算筘号与总经根数
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：棉纺织·环锭纺纱与织造
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：引纬 1200 根/min，卷取 0.5 m/min
                → 每米纬根数 = 1200 / 0.5 = 2400 根/m
                → 纬密 = 2400 / 100 = 24 根/cm = 240 根/10cm
                经密 400 根/10cm、每筘穿入 2 根 → 筘号 = 400/2 = 200 号
                筘幅 160 cm → 筘齿数 = 200 * 16 = 3200 齿 → 总经根数 = 3200 * 2 = 6400 根
  量纲说明：根/10cm = 根/m / 100；筘号按「齿数/10cm」口径，总经根数 = 筘号*筘幅/10*穿入数
*)
FUNCTION FC_DL_WeavingWeftDensityCalc : REAL
VAR_INPUT
    fWeftRate    : REAL := 1200.0;  // 引纬率 [根/min] / Weft insertion rate
    fClothSpeed  : REAL := 0.5;     // 坯布卷取线速 [m/min] / Cloth take-up speed
    fWarpDensity : REAL := 400.0;   // 经密 [根/10cm] / Warp density
    fDentEnds    : REAL := 2.0;     // 每筘齿穿入经纱根数 [根/齿] / Ends per dent
    fReedWidth   : REAL := 160.0;   // 筘幅 [cm] / Reed width
END_VAR
VAR_OUTPUT
    fWeftDensity : REAL;            // 纬密出口 [根/10cm] / Weft density outlet
    fReedNum     : REAL;            // 筘号出口 [齿/10cm] / Reed number outlet
    fTotalEnds   : REAL;            // 总经根数出口 [根] / Total warp ends outlet
    bValid       : BOOL;            // 结果有效 [-] / Result valid
    bFault       : BOOL;            // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault  : BOOL;                // 故障累积位 [-] / Fault accumulator
    _fPerM   : REAL;                // 每米纬根数 [根/m] / Picks per metre
    _fWeft   : REAL;                // 纬密中间量 [根/10cm] / Weft density intermediate
    _fReed   : REAL;                // 筘号中间量 [齿/10cm] / Reed number intermediate
    _fEnds   : REAL;                // 总经根数中间量 [根] / Total ends intermediate
END_VAR
VAR CONSTANT
    WWD_CM_PER_M   : REAL := 100.0;     // 米转厘米基数 [cm/m] / Centimetre per metre
    WWD_WEFT_SPAN  : REAL := 10.0;      // 纬密口径跨度 [cm] / Density span in centimetre
    WWD_EPS        : REAL := 1.0E-6;    // 实数正域容差 [-] / Positive-domain epsilon
    WWD_ENDS_MAX   : REAL := 200000.0;  // 总经根数可表上限 [根] / Total ends representable ceiling
END_VAR

(* 段 1：出口与保持量安全侧预置（R21） *)
fWeftDensity := 0.0;                                // 纬密出口安全初值 [根/10cm] / Safe weft density
fReedNum := 0.0;                                    // 筘号出口安全初值 [齿/10cm] / Safe reed number
fTotalEnds := 0.0;                                  // 总经根数安全初值 [根] / Safe total ends
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fPerM := 0.0;                                      // 中间量清零 [根/m] / Clear picks per metre
_fWeft := 0.0;                                      // 中间量清零 [根/10cm] / Clear weft density
_fReed := 0.0;                                      // 中间量清零 [齿/10cm] / Clear reed number
_fEnds := 0.0;                                      // 中间量清零 [根] / Clear total ends

(* 段 2：非有限闸 —— 全部实数入参（R19 入参集合） *)
IF (fWeftRate <> fWeftRate) OR ((fWeftRate - fWeftRate) <> (fWeftRate - fWeftRate)) THEN
    _bFault := TRUE;                                // 引纬率非有限 / Non-finite weft rate
END_IF
IF (fClothSpeed <> fClothSpeed) OR ((fClothSpeed - fClothSpeed) <> (fClothSpeed - fClothSpeed)) THEN
    _bFault := TRUE;                                // 卷取线速非有限 / Non-finite cloth speed
END_IF
IF (fWarpDensity <> fWarpDensity) OR ((fWarpDensity - fWarpDensity) <> (fWarpDensity - fWarpDensity)) THEN
    _bFault := TRUE;                                // 经密非有限 / Non-finite warp density
END_IF
IF (fDentEnds <> fDentEnds) OR ((fDentEnds - fDentEnds) <> (fDentEnds - fDentEnds)) THEN
    _bFault := TRUE;                                // 每筘穿入数非有限 / Non-finite ends per dent
END_IF
IF (fReedWidth <> fReedWidth) OR ((fReedWidth - fReedWidth) <> (fReedWidth - fReedWidth)) THEN
    _bFault := TRUE;                                // 筘幅非有限 / Non-finite reed width
END_IF

(* 段 3：域闸 —— 正域与可表上限（判据同源于原始值 R24） *)
IF (fWeftRate <= WWD_EPS) OR (fClothSpeed <= WWD_EPS) THEN
    _bFault := TRUE;                                // 引纬率或卷取速度非正，纬密除式失效 / Non-positive divisor
END_IF
IF (fWarpDensity <= WWD_EPS) OR (fDentEnds <= WWD_EPS) OR (fReedWidth <= WWD_EPS) THEN
    _bFault := TRUE;                                // 经密/穿入数/筘幅非正 / Non-positive geometry
END_IF
IF (fWarpDensity > WWD_ENDS_MAX) OR (fReedWidth > WWD_ENDS_MAX) THEN
    _bFault := TRUE;                                // 几何量超可表上限，乘积溢出面 / Geometry beyond ceiling
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fPerM := fWeftRate / fClothSpeed;                              // 每米纬根数 [根/m] / Picks per metre
    _fWeft := _fPerM / WWD_CM_PER_M * WWD_WEFT_SPAN;                // 折算根/10cm [根/10cm] / Picks per 10 cm
    _fReed := fWarpDensity / fDentEnds;                             // 筘号 = 经密 / 穿入数 [齿/10cm] / Reed number
    _fEnds := _fReed * (fReedWidth / WWD_WEFT_SPAN) * fDentEnds;    // 总经根数 [根] / Total warp ends
END_IF

(* 段 4b：中间量非有限复检（R19 中间量集合） *)
IF (_fPerM <> _fPerM) OR ((_fPerM - _fPerM) <> (_fPerM - _fPerM)) THEN
    _bFault := TRUE;                                // 每米根数非有限 / Non-finite picks per metre
END_IF
IF (_fWeft <> _fWeft) OR ((_fWeft - _fWeft) <> (_fWeft - _fWeft)) THEN
    _bFault := TRUE;                                // 纬密非有限 / Non-finite weft density
END_IF
IF (_fReed <> _fReed) OR ((_fReed - _fReed) <> (_fReed - _fReed)) THEN
    _bFault := TRUE;                                // 筘号非有限 / Non-finite reed number
END_IF
IF (_fEnds <> _fEnds) OR ((_fEnds - _fEnds) <> (_fEnds - _fEnds)) THEN
    _bFault := TRUE;                                // 总经根数非有限 / Non-finite total ends
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fWeftDensity := 0.0;                            // 安全侧：纬密出口改写字面量 / Safe literal
    fReedNum := 0.0;                                // 安全侧：筘号出口改写字面量 / Safe literal
    fTotalEnds := 0.0;                              // 安全侧：总经根数改写字面量 / Safe literal
    bValid := FALSE;                                // 有效性置假 [-] / Invalid
ELSE
    fWeftDensity := _fWeft;                         // 纬密出口 [根/10cm] / Weft density outlet
    fReedNum := _fReed;                             // 筘号出口 [齿/10cm] / Reed number outlet
    fTotalEnds := _fEnds;                           // 总经根数出口 [根] / Total ends outlet
    bValid := TRUE;                                 // 有效性置真 [-] / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像输出 [-] / Fault mirror
FC_DL_WeavingWeftDensityCalc := fWeftDensity;       // 返回值取纬密 / Return weft density
END_FUNCTION
