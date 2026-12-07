(*
  FC_DL_MdfMatDensityCalc — 板坯铺装体积密度由定量、含水率与板坯厚度换算
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：中密度纤维板 MDF 生产线
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：绝干定量 12.96 kg/m2，含水率 12.0 %，铺装厚度 180.0 mm
                → 湿坯定量 = 12.96*1.12 = 14.515 kg/m2
                → 铺装体积密度 = 14.515 / 0.180 = 80.64 kg/m3
                → 压实比（成品密度 720 / 铺装密度）= 8.93 倍
  量纲说明：厚度 mm 除 1000 转 m；体积密度 kg/m3 = 面密度 kg/m2 ÷ 厚度 m
*)
FUNCTION FC_DL_MdfMatDensityCalc : REAL
VAR_INPUT
    fMatWeight  : REAL := 12.96;    // 绝干板坯定量 [kg/m2] / Oven-dry mat weight per area
    fMoisture   : REAL := 12.0;     // 纤维含水率 [%] / Fibre moisture content
    fMatThickMm : REAL := 180.0;    // 铺装板坯厚度 [mm] / Formed mat thickness
    fBoardDensity : REAL := 720.0;  // 成品目标密度 [kg/m3] / Target board density
END_VAR
VAR_OUTPUT
    fWetWeight : REAL;              // 湿坯定量 [kg/m2] / Wet mat weight per area
    fMatDensity : REAL;             // 铺装体积密度 [kg/m3] / Mat bulk density
    fCompressRatio : REAL;          // 压实比（成品密度/铺装密度）[-] / Compression ratio
    bValid     : BOOL;              // 结果有效 [-] / Result valid
    bFault     : BOOL;              // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                 // 故障累积位 [-] / Fault accumulator
    _fWet   : REAL;                 // 湿坯定量中间量 [kg/m2] / Wet weight intermediate
    _fDens  : REAL;                 // 铺装密度中间量 [kg/m3] / Mat density intermediate
    _fRatio : REAL;                 // 压实比中间量 [-] / Compression ratio intermediate
END_VAR
VAR CONSTANT
    MMD_PCT      : REAL := 100.0;   // 百分比基数 [%] / Percent base
    MMD_MM_TO_M  : REAL := 1000.0;  // 毫米转米基数 [mm/m] / Millimetre per metre
    MMD_MC_MAX   : REAL := 100.0;   // 含水率可置信上限 [%] / Moisture ceiling
    MMD_DENS_MAX : REAL := 1500.0;  // 密度可表上限 [kg/m3] / Density ceiling
    MMD_EPS      : REAL := 1.0E-6;  // 实数容差 [-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fWetWeight := 0.0;                                  // 湿坯定量出口安全初值 [kg/m2] / Safe wet weight
fMatDensity := 0.0;                                 // 铺装密度出口安全初值 [kg/m3] / Safe mat density
fCompressRatio := 0.0;                              // 压实比出口安全初值 [-] / Safe ratio
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fWet := 0.0;                                       // 中间量清零 [kg/m2] / Clear wet weight
_fDens := 0.0;                                      // 中间量清零 [kg/m3] / Clear mat density
_fRatio := 0.0;                                     // 中间量清零 [-] / Clear ratio

(* 段 2：非有限闸 —— 四个实数入参（R19 第一集） *)
IF (fMatWeight <> fMatWeight) OR ((fMatWeight - fMatWeight) <> (fMatWeight - fMatWeight)) THEN
    _bFault := TRUE;                                // 定量非有限 / Non-finite mat weight
END_IF
IF (fMoisture <> fMoisture) OR ((fMoisture - fMoisture) <> (fMoisture - fMoisture)) THEN
    _bFault := TRUE;                                // 含水率非有限 / Non-finite moisture
END_IF
IF (fMatThickMm <> fMatThickMm) OR ((fMatThickMm - fMatThickMm) <> (fMatThickMm - fMatThickMm)) THEN
    _bFault := TRUE;                                // 板坯厚度非有限 / Non-finite mat thickness
END_IF
IF (fBoardDensity <> fBoardDensity) OR ((fBoardDensity - fBoardDensity) <> (fBoardDensity - fBoardDensity)) THEN
    _bFault := TRUE;                                // 成品密度非有限 / Non-finite board density
END_IF

(* 段 3：域闸 —— 厚度正域（分母）、含水率与密度区间 *)
IF (fMatThickMm <= MMD_EPS) THEN
    _bFault := TRUE;                                // 板坯厚度非正，体积密度除式失效 / Non-positive thickness
END_IF
IF (fMatWeight <= 0.0) THEN
    _bFault := TRUE;                                // 定量非正 / Non-positive mat weight
END_IF
IF (fMoisture < 0.0) OR (fMoisture > MMD_MC_MAX) THEN
    _bFault := TRUE;                                // 含水率越域 / Moisture out of range
END_IF
IF (fBoardDensity <= 0.0) OR (fBoardDensity > MMD_DENS_MAX) THEN
    _bFault := TRUE;                                // 成品密度越域 / Board density out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fWet := fMatWeight * (1.0 + fMoisture / MMD_PCT);                        // 湿坯定量 [kg/m2] / Wet weight
    _fDens := _fWet / (fMatThickMm / MMD_MM_TO_M);                            // 铺装体积密度 [kg/m3] / Mat density
    IF _fDens > MMD_EPS THEN
        _fRatio := fBoardDensity / _fDens;                                    // 压实比 [-] / Compression ratio
    ELSE
        _bFault := TRUE;                                                      // 铺装密度近零，压实比除式失效 / Zero density
    END_IF
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fWet <> _fWet) OR ((_fWet - _fWet) <> (_fWet - _fWet)) THEN
    _bFault := TRUE;                                // 湿坯定量非有限 / Non-finite wet weight
END_IF
IF (_fDens <> _fDens) OR ((_fDens - _fDens) <> (_fDens - _fDens)) THEN
    _bFault := TRUE;                                // 铺装密度非有限 / Non-finite mat density
END_IF
IF (_fRatio <> _fRatio) OR ((_fRatio - _fRatio) <> (_fRatio - _fRatio)) THEN
    _bFault := TRUE;                                // 压实比非有限 / Non-finite ratio
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fWetWeight := 0.0;                              // 安全侧：湿坯定量改写字面量 / Safe literal
    fMatDensity := 0.0;                             // 安全侧：铺装密度改写字面量 / Safe literal
    fCompressRatio := 0.0;                          // 安全侧：压实比改写字面量 / Safe literal
    bValid := FALSE;                                // 无效 / Invalid
ELSE
    fWetWeight := _fWet;                            // 湿坯定量出口 [kg/m2] / Wet weight outlet
    fMatDensity := _fDens;                          // 铺装密度出口 [kg/m3] / Mat density outlet
    fCompressRatio := _fRatio;                      // 压实比出口 [-] / Ratio outlet
    bValid := TRUE;                                 // 有效 / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像 / Fault mirror
FC_DL_MdfMatDensityCalc := fMatDensity;             // 返回值取铺装体积密度 / Return mat density
END_FUNCTION
