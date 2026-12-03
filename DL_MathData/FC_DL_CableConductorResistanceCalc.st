(*
  FC_DL_CableConductorResistanceCalc — 导体直流电阻 20 ℃ 折算，含绞合系数与温度系数修正
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：电线电缆·绞线/绕包/铠装/护套
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：截面 25.0 mm2，长度 1000 m，绞合系数 1.02，实测温度 70.0 ℃，铜导体
                → 20 ℃ 电阻 = 0.017241 * 1000 / 25.0 * 1.02 = 0.68964 * 1.02 = 0.70344 Ω
                → 70 ℃ 电阻 = 0.70344 * (1 + 0.00393*50.0) = 0.70344 * 1.19650 = 0.84168 Ω
  量纲说明：铜 20 ℃ 电阻率 0.017241 Ω*mm2/m；温度系数 0.00393 1/℃；绞合系数含绞入长度增量
*)
FUNCTION FC_DL_CableConductorResistanceCalc : REAL
VAR_INPUT
    fAreaMm2     : REAL := 25.0;     // 导体标称截面 [mm2] / Nominal conductor cross-section
    fLengthM     : REAL := 1000.0;   // 导体长度 [m] / Conductor length
    fStrandFactor : REAL := 1.02;    // 绞合系数（含绞入率）[-] / Stranding factor
    fTempC       : REAL := 20.0;     // 导体实测温度 [℃] / Conductor temperature
    fRho20       : REAL := 0.017241; // 20 ℃ 电阻率（铜）[Ω*mm2/m] / Resistivity at 20 degC
END_VAR
VAR_OUTPUT
    fR20     : REAL;                 // 20 ℃ 折算电阻 [Ω] / Resistance at 20 degC
    fRt      : REAL;                 // 实测温度下电阻 [Ω] / Resistance at measured temperature
    fKt      : REAL;                 // 温度修正系数 [-] / Temperature correction factor
    bValid   : BOOL;                 // 结果有效 [-] / Result valid
    bFault   : BOOL;                 // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                  // 故障累积位 [-] / Fault accumulator
    _fR20   : REAL;                  // 20 ℃ 电阻中间量 [Ω] / Resistance intermediate
    _fKt    : REAL;                  // 温度系数中间量 [-] / Temperature factor intermediate
    _fRt    : REAL;                  // 实测温度电阻中间量 [Ω] / Resistance at temperature
END_VAR
VAR CONSTANT
    CCR_ALPHA    : REAL := 0.00393;  // 铜温度系数 [1/℃] / Copper temperature coefficient
    CCR_T_REF    : REAL := 20.0;     // 参考温度 [℃] / Reference temperature
    CCR_T_MIN    : REAL := -40.0;    // 温度可置信下限 [℃] / Temperature lower bound
    CCR_T_MAX    : REAL := 200.0;    // 温度可置信上限 [℃] / Temperature upper bound
    CCR_STRAND_MAX : REAL := 1.5;    // 绞合系数上限 [-] / Stranding factor ceiling
    CCR_RHO_MAX  : REAL := 0.1;      // 电阻率可表上限 [Ω*mm2/m] / Resistivity ceiling
    CCR_EPS      : REAL := 1.0E-9;   // 实数容差（电阻量级）[-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fR20 := 0.0;                                        // 20 ℃ 电阻出口安全初值 [Ω] / Safe R20
fRt := 0.0;                                         // 实测温度电阻出口安全初值 [Ω] / Safe Rt
fKt := 1.0;                                         // 温度系数安全初值（中性）[-] / Neutral factor
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fR20 := 0.0;                                       // 中间量清零 [Ω] / Clear R20
_fKt := 1.0;                                        // 中间量中性 [-] / Neutral factor
_fRt := 0.0;                                        // 中间量清零 [Ω] / Clear Rt

(* 段 2：非有限闸 —— 五个实数入参（R19 第一集） *)
IF (fAreaMm2 <> fAreaMm2) OR ((fAreaMm2 - fAreaMm2) <> (fAreaMm2 - fAreaMm2)) THEN
    _bFault := TRUE;                                // 截面非有限 / Non-finite area
END_IF
IF (fLengthM <> fLengthM) OR ((fLengthM - fLengthM) <> (fLengthM - fLengthM)) THEN
    _bFault := TRUE;                                // 长度非有限 / Non-finite length
END_IF
IF (fStrandFactor <> fStrandFactor) OR ((fStrandFactor - fStrandFactor) <> (fStrandFactor - fStrandFactor)) THEN
    _bFault := TRUE;                                // 绞合系数非有限 / Non-finite stranding factor
END_IF
IF (fTempC <> fTempC) OR ((fTempC - fTempC) <> (fTempC - fTempC)) THEN
    _bFault := TRUE;                                // 温度非有限 / Non-finite temperature
END_IF
IF (fRho20 <> fRho20) OR ((fRho20 - fRho20) <> (fRho20 - fRho20)) THEN
    _bFault := TRUE;                                // 电阻率非有限 / Non-finite resistivity
END_IF

(* 段 3：域闸 —— 截面正域（分母）、长度正域、绞合系数与温度区间 *)
IF (fAreaMm2 <= CCR_EPS) THEN
    _bFault := TRUE;                                // 截面非正，电阻除式失效 / Non-positive area
END_IF
IF (fLengthM <= 0.0) THEN
    _bFault := TRUE;                                // 长度非正 / Non-positive length
END_IF
IF (fStrandFactor < 1.0) OR (fStrandFactor > CCR_STRAND_MAX) THEN
    _bFault := TRUE;                                // 绞合系数须 >= 1 且不超上限 / Stranding factor out of range
END_IF
IF (fTempC < CCR_T_MIN) OR (fTempC > CCR_T_MAX) THEN
    _bFault := TRUE;                                // 温度越域 / Temperature out of range
END_IF
IF (fRho20 <= CCR_EPS) OR (fRho20 > CCR_RHO_MAX) THEN
    _bFault := TRUE;                                // 电阻率越域 / Resistivity out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fR20 := fRho20 * fLengthM / fAreaMm2 * fStrandFactor;                   // 20 ℃ 电阻 [Ω] / R at 20 degC
    _fKt := 1.0 + CCR_ALPHA * (fTempC - CCR_T_REF);                          // 温度修正系数 [-] / Temperature factor
    _fRt := _fR20 * _fKt;                                                    // 实测温度电阻 [Ω] / R at temperature
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fR20 <> _fR20) OR ((_fR20 - _fR20) <> (_fR20 - _fR20)) THEN
    _bFault := TRUE;                                // 20 ℃ 电阻非有限 / Non-finite R20
END_IF
IF (_fKt <> _fKt) OR ((_fKt - _fKt) <> (_fKt - _fKt)) THEN
    _bFault := TRUE;                                // 温度系数非有限 / Non-finite factor
END_IF
IF (_fRt <> _fRt) OR ((_fRt - _fRt) <> (_fRt - _fRt)) THEN
    _bFault := TRUE;                                // 实测温度电阻非有限 / Non-finite Rt
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fR20 := 0.0;                                    // 安全侧：R20 改写字面量 / Safe literal
    fRt := 0.0;                                     // 安全侧：Rt 改写字面量 / Safe literal
    fKt := 1.0;                                     // 安全侧：温度系数回中性 / Neutral literal
    bValid := FALSE;                                // 无效 / Invalid
ELSE
    fR20 := _fR20;                                  // 20 ℃ 电阻出口 [Ω] / R20 outlet
    fRt := _fRt;                                    // 实测温度电阻出口 [Ω] / Rt outlet
    fKt := _fKt;                                    // 温度系数出口 [-] / Factor outlet
    bValid := TRUE;                                 // 有效 / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像 / Fault mirror
FC_DL_CableConductorResistanceCalc := fR20;         // 返回值取 20 ℃ 电阻 / Return R20
END_FUNCTION
