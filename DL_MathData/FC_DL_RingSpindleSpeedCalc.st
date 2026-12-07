(*
  FC_DL_RingSpindleSpeedCalc — 环锭细纱机锭速与卷绕线速换算，含锭带滑溜率修正与捻度折算
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：棉纺织·环锭纺纱与织造
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：1440 r/min 电机，带轮 180 mm / 锭盘 22 mm，滑溜 2 %
                → 传动比 = 180/22 = 8.1818
                → 锭速 = 1440 * 8.1818 * 0.98 = 11546.18 r/min
                → 筒管 42 mm，线速 = pi * 0.042 * 11546.18 = 1523.2 m/min
                → 捻度 = 11546.18 / 1523.2 = 7.580 捻/m
  量纲说明：锭速 r/min，直径 mm 除 1000 转 m，故线速 = pi * (D/1000) * n，单位 m/min
*)
FUNCTION FC_DL_RingSpindleSpeedCalc : REAL
VAR_INPUT
    fMotorRpm       : REAL := 1440.0;                       // 电机转速 [r/min] / Motor speed
    fMotorPulleyDia : REAL := 180.0;                        // 电机带轮节圆直径 [mm] / Motor pulley pitch diameter
    fWhorlDia       : REAL := 22.0;                         // 锭盘直径 [mm] / Spindle whorl diameter
    fSlipRate       : REAL := 0.02;                         // 锭带滑溜率，域 (0, 0.2] [-] / Belt slip rate
    fBobbinDia      : REAL := 42.0;                         // 卷绕筒管直径 [mm] / Winding bobbin diameter
END_VAR
VAR_OUTPUT
    fSpindleRpm   : REAL;                                   // 修正后锭速 [r/min] / Corrected spindle speed
    fWindingSpeed : REAL;                                   // 卷绕线速 [m/min] / Winding linear speed
    fTwistTpm     : REAL;                                   // 捻度 [捻/m] / Twist per metre
    bValid        : BOOL;                                   // 结果有效 [-] / Result valid
    bFault        : BOOL;                                   // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;             // 故障累积位 [-] / Fault accumulator
    _fRatio : REAL;             // 带轮传动比 [-] / Pulley ratio
    _fRpm   : REAL;             // 修正锭速中间量 [r/min] / Corrected speed intermediate
    _fVlin  : REAL;             // 线速中间量 [m/min] / Linear speed intermediate
    _fTwist : REAL;             // 捻度中间量 [捻/m] / Twist intermediate
END_VAR
VAR CONSTANT
    RSS_PI      : REAL := 3.14159265;   // 圆周率 [-] / Pi
    RSS_MM_TO_M : REAL := 0.001;        // 毫米转米系数 [m/mm] / Millimetre to metre
    RSS_EPS     : REAL := 1.0E-6;       // 实数正域容差 [-] / Positive-domain epsilon
    RSS_SLIP_MAX : REAL := 0.2;         // 滑溜率上限（超过则传动不可信）[-] / Slip upper limit
END_VAR

(* 段 1：出口与保持量安全侧预置（R21） *)
fSpindleRpm := 0.0;                                 // 锭速出口安全初值 [r/min] / Safe spindle speed
fWindingSpeed := 0.0;                               // 线速出口安全初值 [m/min] / Safe linear speed
fTwistTpm := 0.0;                                   // 捻度出口安全初值 [捻/m] / Safe twist
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fRatio := 0.0;                                     // 传动比清零 [-] / Clear ratio
_fRpm := 0.0;                                       // 锭速中间量清零 [r/min] / Clear speed
_fVlin := 0.0;                                      // 线速中间量清零 [m/min] / Clear linear speed
_fTwist := 0.0;                                     // 捻度中间量清零 [捻/m] / Clear twist

(* 段 2：非有限闸 —— 全部实数入参（R19 入参集合，含换算量与限值） *)
IF (fMotorRpm <> fMotorRpm) OR ((fMotorRpm - fMotorRpm) <> (fMotorRpm - fMotorRpm)) THEN
    _bFault := TRUE;                                // 电机转速非有限 / Non-finite motor speed
END_IF
IF (fMotorPulleyDia <> fMotorPulleyDia) OR ((fMotorPulleyDia - fMotorPulleyDia) <> (fMotorPulleyDia - fMotorPulleyDia)) THEN
    _bFault := TRUE;                                // 带轮直径非有限 / Non-finite pulley diameter
END_IF
IF (fWhorlDia <> fWhorlDia) OR ((fWhorlDia - fWhorlDia) <> (fWhorlDia - fWhorlDia)) THEN
    _bFault := TRUE;                                // 锭盘直径非有限 / Non-finite whorl diameter
END_IF
IF (fSlipRate <> fSlipRate) OR ((fSlipRate - fSlipRate) <> (fSlipRate - fSlipRate)) THEN
    _bFault := TRUE;                                // 滑溜率非有限 / Non-finite slip rate
END_IF
IF (fBobbinDia <> fBobbinDia) OR ((fBobbinDia - fBobbinDia) <> (fBobbinDia - fBobbinDia)) THEN
    _bFault := TRUE;                                // 筒管直径非有限 / Non-finite bobbin diameter
END_IF

(* 段 3：域闸 —— 正域与滑溜率区间（判据同源于原始值 R24） *)
IF (fMotorRpm <= RSS_EPS) OR (fMotorPulleyDia <= RSS_EPS) OR (fWhorlDia <= RSS_EPS) OR (fBobbinDia <= RSS_EPS) THEN
    _bFault := TRUE;                                // 转速或直径非正，传动比与线速不可信 / Non-positive divisor
END_IF
IF (fSlipRate < 0.0) OR (fSlipRate > RSS_SLIP_MAX) THEN
    _bFault := TRUE;                                // 滑溜率越域（上限外传动关系失效） / Slip out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fRatio := fMotorPulleyDia / fWhorlDia;                     // 带轮传动比 [-] / Pulley ratio
    _fRpm := fMotorRpm * _fRatio * (1.0 - fSlipRate);           // 滑溜修正后锭速 [r/min] / Corrected speed
    _fVlin := RSS_PI * (fBobbinDia * RSS_MM_TO_M) * _fRpm;      // 卷绕线速 [m/min] / Winding speed
    IF _fVlin > RSS_EPS THEN
        _fTwist := _fRpm / _fVlin;                              // 捻度 [捻/m] / Twist per metre
    ELSE
        _bFault := TRUE;                                        // 线速近零，捻度除式失效 / Zero winding speed
    END_IF
END_IF

(* 段 4b：中间量非有限复检（R19 中间量集合） *)
IF (_fRatio <> _fRatio) OR ((_fRatio - _fRatio) <> (_fRatio - _fRatio)) THEN
    _bFault := TRUE;                                // 传动比非有限 / Non-finite ratio
END_IF
IF (_fRpm <> _fRpm) OR ((_fRpm - _fRpm) <> (_fRpm - _fRpm)) THEN
    _bFault := TRUE;                                // 锭速非有限 / Non-finite speed
END_IF
IF (_fVlin <> _fVlin) OR ((_fVlin - _fVlin) <> (_fVlin - _fVlin)) THEN
    _bFault := TRUE;                                // 线速非有限 / Non-finite linear speed
END_IF
IF (_fTwist <> _fTwist) OR ((_fTwist - _fTwist) <> (_fTwist - _fTwist)) THEN
    _bFault := TRUE;                                // 捻度非有限 / Non-finite twist
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fSpindleRpm := 0.0;                             // 安全侧：锭速出口改写字面量 / Safe literal
    fWindingSpeed := 0.0;                           // 安全侧：线速出口改写字面量 / Safe literal
    fTwistTpm := 0.0;                               // 安全侧：捻度出口改写字面量 / Safe literal
    bValid := FALSE;                                // 有效性置假 [-] / Invalid
ELSE
    fSpindleRpm := _fRpm;                           // 锭速出口 [r/min] / Spindle speed outlet
    fWindingSpeed := _fVlin;                        // 线速出口 [m/min] / Linear speed outlet
    fTwistTpm := _fTwist;                           // 捻度出口 [捻/m] / Twist outlet
    bValid := TRUE;                                 // 有效性置真 [-] / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像输出 [-] / Fault mirror
FC_DL_RingSpindleSpeedCalc := fSpindleRpm;          // 返回值取修正后锭速 / Return spindle speed
END_FUNCTION
