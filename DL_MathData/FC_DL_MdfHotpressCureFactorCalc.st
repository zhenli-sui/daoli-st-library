(*
  FC_DL_MdfHotpressCureFactorCalc — 热压固化因子（温度-时间等效）换算与达标判定
  分类：DL_MathData | 复杂度：C2 | 轮次：R101 | 族：中密度纤维板 MDF 生产线
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：板厚 18.0 mm，单位厚度热压时间 0.50 min/mm，热压板温 180.0 ℃，基准 100.0 ℃，
                温度系数 0.05 1/℃，固化因子下限 40.0 等效分钟
                → 热压时间 = 0.50*18.0 = 9.00 min
                → 温度等效系数 = 1 + 0.05*(180.0-100.0) = 5.00
                → 固化因子 = 9.00*5.00 = 45.00 等效分钟
                → 45.00 >= 40.00 → bCureOk = TRUE
  模型口径说明：本件采用「线性温度等效」CF = t*(1 + k*(T-Tref))，为工程近似式（避免引入指数原语，
                依 R140 不得在非内核件内联 EXPT）；适用域 |T-Tref| <= 120 ℃，超域判组态故障
  适用域取值依据：热压固化常用板温 180~200 ℃、等效基准 100 ℃，即实际温差 80~100 ℃；
                MHC_DT_MAX 取 120 ℃ 覆盖常用域并留 20 ℃ 裕度（R101 返修：原 60 ℃ 会使工程量纲
                校验段的 180/100 ℃ 算例与 VAR_INPUT 默认组合 ΔT=80 ℃ 直接落组态故障）
*)
FUNCTION FC_DL_MdfHotpressCureFactorCalc : REAL
VAR_INPUT
    fThickMm    : REAL := 18.0;     // 板厚 [mm] / Board thickness
    fTimePerMm  : REAL := 0.50;     // 单位厚度热压时间 [min/mm] / Press time per millimetre
    fPlatenTemp : REAL := 180.0;    // 热压板温度 [℃] / Platen temperature
    fTempRef    : REAL := 100.0;    // 温度等效基准 [℃] / Temperature reference
    fTempK      : REAL := 0.05;     // 温度等效系数 [1/℃] / Temperature coefficient
    fCureMin    : REAL := 40.0;     // 固化因子下限 [等效 min] / Cure factor lower limit
END_VAR
VAR_OUTPUT
    fPressTime  : REAL;             // 热压时间 [min] / Press time
    fTempFactor : REAL;             // 温度等效系数 [-] / Temperature factor
    fCureFactor : REAL;             // 固化因子 [等效 min] / Cure factor
    bCureOk     : BOOL;             // 固化达标 [-] / Cure passed
    bValid      : BOOL;             // 结果有效 [-] / Result valid
    bFault      : BOOL;             // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                 // 故障累积位 [-] / Fault accumulator
    _fTime  : REAL;                 // 热压时间中间量 [min] / Press time intermediate
    _fKt    : REAL;                 // 温度系数中间量 [-] / Temperature factor intermediate
    _fCure  : REAL;                 // 固化因子中间量 [等效 min] / Cure factor intermediate
END_VAR
VAR CONSTANT
    MHC_DT_MAX   : REAL := 120.0;   // 温度偏差适用域 ±[℃]（覆盖热压常用 80~100 并留 20 裕度）/ Temperature deviation domain
    MHC_CURE_MAX : REAL := 10000.0; // 固化因子可表上限 [等效 min] / Cure ceiling
    MHC_EPS      : REAL := 1.0E-6;  // 实数容差 [-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fPressTime := 0.0;                                  // 热压时间出口安全初值 [min] / Safe press time
fTempFactor := 1.0;                                 // 温度系数出口安全初值（中性）[-] / Neutral factor
fCureFactor := 0.0;                                 // 固化因子出口安全初值 [等效 min] / Safe cure factor
bCureOk := FALSE;                                   // 判定初始为不达标（安全侧） / Fail-safe initially
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fTime := 0.0;                                      // 中间量清零 [min] / Clear press time
_fKt := 1.0;                                        // 中间量中性 [-] / Neutral factor
_fCure := 0.0;                                      // 中间量清零 [等效 min] / Clear cure factor

(* 段 2：非有限闸 —— 六个实数入参（R19 第一集，含限值入参 fCureMin） *)
IF (fThickMm <> fThickMm) OR ((fThickMm - fThickMm) <> (fThickMm - fThickMm)) THEN
    _bFault := TRUE;                                // 板厚非有限 / Non-finite thickness
END_IF
IF (fTimePerMm <> fTimePerMm) OR ((fTimePerMm - fTimePerMm) <> (fTimePerMm - fTimePerMm)) THEN
    _bFault := TRUE;                                // 单位时间非有限 / Non-finite time per millimetre
END_IF
IF (fPlatenTemp <> fPlatenTemp) OR ((fPlatenTemp - fPlatenTemp) <> (fPlatenTemp - fPlatenTemp)) THEN
    _bFault := TRUE;                                // 板温非有限 / Non-finite platen temperature
END_IF
IF (fTempRef <> fTempRef) OR ((fTempRef - fTempRef) <> (fTempRef - fTempRef)) THEN
    _bFault := TRUE;                                // 基准温度非有限 / Non-finite reference
END_IF
IF (fTempK <> fTempK) OR ((fTempK - fTempK) <> (fTempK - fTempK)) THEN
    _bFault := TRUE;                                // 温度系数非有限 / Non-finite temperature coefficient
END_IF
IF (fCureMin <> fCureMin) OR ((fCureMin - fCureMin) <> (fCureMin - fCureMin)) THEN
    _bFault := TRUE;                                // 固化下限非有限 / Non-finite cure limit
END_IF

(* 段 3：域闸 —— 正域与适用域（线性模型仅在小偏差域成立） *)
IF (fThickMm <= MHC_EPS) THEN
    _bFault := TRUE;                                // 板厚非正 / Non-positive thickness
END_IF
IF (fTimePerMm <= 0.0) THEN
    _bFault := TRUE;                                // 单位热压时间非正 / Non-positive unit time
END_IF
IF (fTempK <= 0.0) THEN
    _bFault := TRUE;                                // 温度系数非正（模型方向性） / Non-positive coefficient
END_IF
IF ABS(fPlatenTemp - fTempRef) > MHC_DT_MAX THEN
    _bFault := TRUE;                                // 温度偏差超线性模型适用域 / Beyond linear model domain
END_IF
IF (fCureMin <= 0.0) OR (fCureMin > MHC_CURE_MAX) THEN
    _bFault := TRUE;                                // 固化下限越域 / Cure limit out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fTime := fTimePerMm * fThickMm;                                          // 热压时间 [min] / Press time
    _fKt := 1.0 + fTempK * (fPlatenTemp - fTempRef);                          // 温度等效系数 [-] / Temperature factor
    _fCure := _fTime * _fKt;                                                  // 固化因子 [等效 min] / Cure factor
    IF _fCure > MHC_CURE_MAX THEN
        _bFault := TRUE;                                                      // 固化因子超可表上限 / Cure beyond ceiling
    END_IF
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fTime <> _fTime) OR ((_fTime - _fTime) <> (_fTime - _fTime)) THEN
    _bFault := TRUE;                                // 热压时间非有限 / Non-finite press time
END_IF
IF (_fKt <> _fKt) OR ((_fKt - _fKt) <> (_fKt - _fKt)) THEN
    _bFault := TRUE;                                // 温度系数非有限 / Non-finite factor
END_IF
IF (_fCure <> _fCure) OR ((_fCure - _fCure) <> (_fCure - _fCure)) THEN
    _bFault := TRUE;                                // 固化因子非有限 / Non-finite cure factor
END_IF

(* 段 5：统一出口闸（唯一裁决点；判定与出口同源于固化因子，R19/R22/R24） *)
IF _bFault THEN
    fPressTime := 0.0;                              // 安全侧：热压时间改写字面量 / Safe literal
    fTempFactor := 1.0;                             // 安全侧：温度系数回中性 / Neutral literal
    fCureFactor := 0.0;                             // 安全侧：固化因子改写字面量 / Safe literal
    bCureOk := FALSE;                               // 安全侧：判定不达标 / Fail-safe
    bValid := FALSE;                                // 无效 / Invalid
ELSE
    fPressTime := _fTime;                           // 热压时间出口 [min] / Press time outlet
    fTempFactor := _fKt;                            // 温度系数出口 [-] / Factor outlet
    fCureFactor := _fCure;                          // 固化因子出口 [等效 min] / Cure outlet
    bCureOk := _fCure >= fCureMin;                  // 达标判定（与出口同源） / Cure judgement
    bValid := TRUE;                                 // 有效 / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像 / Fault mirror
FC_DL_MdfHotpressCureFactorCalc := fCureFactor;     // 返回值取固化因子 / Return cure factor
END_FUNCTION
