(*
  FC_DL_MdfFiberResinRatioCalc — 纤维施胶比（绝干树脂/绝干纤维）与胶耗换算
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：中密度纤维板 MDF 生产线
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：绝干纤维 1000 kg，胶液 160 kg，胶液固含量 50 %，板密度 720 kg/m3
                → 绝干树脂 = 160*0.50 = 80.0 kg
                → 施胶比 = 80.0/1000.0*100 = 8.000 %
                → 胶耗（绝干树脂/板体积）= 720*0.08 = 57.60 kg/m3
  量纲说明：施胶比为质量百分数；胶耗按板密度乘施胶比得 kg 绝干树脂每 m3 板
*)
FUNCTION FC_DL_MdfFiberResinRatioCalc : REAL
VAR_INPUT
    fFiberDryKg    : REAL := 1000.0;  // 绝干纤维质量 [kg] / Oven-dry fibre mass
    fResinLiquidKg : REAL := 160.0;   // 胶液质量 [kg] / Resin liquid mass
    fResinSolidPct : REAL := 50.0;    // 胶液固含量 [%] / Resin solid content
    fBoardDensity  : REAL := 720.0;   // 成品板密度 [kg/m3] / Board density
END_VAR
VAR_OUTPUT
    fResinDryKg : REAL;               // 绝干树脂质量 [kg] / Oven-dry resin mass
    fRatioPct   : REAL;               // 施胶比（绝干树脂/绝干纤维）[%] / Resin ratio
    fGluePerM3  : REAL;               // 胶耗（绝干树脂每 m3 板）[kg/m3] / Glue consumption per cubic metre
    bValid      : BOOL;               // 结果有效 [-] / Result valid
    bFault      : BOOL;               // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                   // 故障累积位 [-] / Fault accumulator
    _fDry   : REAL;                   // 绝干树脂中间量 [kg] / Dry resin intermediate
    _fRatio : REAL;                   // 施胶比中间量 [%] / Ratio intermediate
    _fGlue  : REAL;                   // 胶耗中间量 [kg/m3] / Glue intermediate
END_VAR
VAR CONSTANT
    MFR_PCT      : REAL := 100.0;     // 百分比基数 [%] / Percent base
    MFR_RATIO_MAX : REAL := 60.0;     // 施胶比可置信上限 [%] / Ratio ceiling
    MFR_DENS_MAX : REAL := 1500.0;    // 板密度可表上限 [kg/m3] / Density ceiling
    MFR_EPS      : REAL := 1.0E-6;    // 实数容差 [-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fResinDryKg := 0.0;                                 // 绝干树脂出口安全初值 [kg] / Safe dry resin
fRatioPct := 0.0;                                   // 施胶比出口安全初值 [%] / Safe ratio
fGluePerM3 := 0.0;                                  // 胶耗出口安全初值 [kg/m3] / Safe glue
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fDry := 0.0;                                       // 中间量清零 [kg] / Clear dry resin
_fRatio := 0.0;                                     // 中间量清零 [%] / Clear ratio
_fGlue := 0.0;                                      // 中间量清零 [kg/m3] / Clear glue

(* 段 2：非有限闸 —— 四个实数入参（R19 第一集） *)
IF (fFiberDryKg <> fFiberDryKg) OR ((fFiberDryKg - fFiberDryKg) <> (fFiberDryKg - fFiberDryKg)) THEN
    _bFault := TRUE;                                // 绝干纤维非有限 / Non-finite fibre mass
END_IF
IF (fResinLiquidKg <> fResinLiquidKg) OR ((fResinLiquidKg - fResinLiquidKg) <> (fResinLiquidKg - fResinLiquidKg)) THEN
    _bFault := TRUE;                                // 胶液质量非有限 / Non-finite liquid resin
END_IF
IF (fResinSolidPct <> fResinSolidPct) OR ((fResinSolidPct - fResinSolidPct) <> (fResinSolidPct - fResinSolidPct)) THEN
    _bFault := TRUE;                                // 固含量非有限 / Non-finite solid content
END_IF
IF (fBoardDensity <> fBoardDensity) OR ((fBoardDensity - fBoardDensity) <> (fBoardDensity - fBoardDensity)) THEN
    _bFault := TRUE;                                // 板密度非有限 / Non-finite density
END_IF

(* 段 3：域闸 —— 分母正域与区间 *)
IF (fFiberDryKg <= MFR_EPS) THEN
    _bFault := TRUE;                                // 绝干纤维非正（施胶比分母） / Non-positive fibre mass
END_IF
IF (fResinLiquidKg < 0.0) THEN
    _bFault := TRUE;                                // 胶液负值 / Negative liquid resin
END_IF
IF (fResinSolidPct <= 0.0) OR (fResinSolidPct > MFR_PCT) THEN
    _bFault := TRUE;                                // 固含量越域 / Solid content out of range
END_IF
IF (fBoardDensity <= 0.0) OR (fBoardDensity > MFR_DENS_MAX) THEN
    _bFault := TRUE;                                // 板密度越域 / Density out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fDry := fResinLiquidKg * fResinSolidPct / MFR_PCT;                      // 绝干树脂 [kg] / Dry resin
    _fRatio := _fDry / fFiberDryKg * MFR_PCT;                                // 施胶比 [%] / Resin ratio
    IF _fRatio > MFR_RATIO_MAX THEN
        _bFault := TRUE;                                                     // 施胶比超可置信上限（配比错） / Ratio beyond ceiling
    END_IF
    _fGlue := fBoardDensity * (_fRatio / MFR_PCT);                           // 胶耗 [kg/m3] / Glue per cubic metre
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fDry <> _fDry) OR ((_fDry - _fDry) <> (_fDry - _fDry)) THEN
    _bFault := TRUE;                                // 绝干树脂非有限 / Non-finite dry resin
END_IF
IF (_fRatio <> _fRatio) OR ((_fRatio - _fRatio) <> (_fRatio - _fRatio)) THEN
    _bFault := TRUE;                                // 施胶比非有限 / Non-finite ratio
END_IF
IF (_fGlue <> _fGlue) OR ((_fGlue - _fGlue) <> (_fGlue - _fGlue)) THEN
    _bFault := TRUE;                                // 胶耗非有限 / Non-finite glue
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fResinDryKg := 0.0;                             // 安全侧：绝干树脂改写字面量 / Safe literal
    fRatioPct := 0.0;                               // 安全侧：施胶比改写字面量 / Safe literal
    fGluePerM3 := 0.0;                              // 安全侧：胶耗改写字面量 / Safe literal
    bValid := FALSE;                                // 无效 / Invalid
ELSE
    fResinDryKg := _fDry;                           // 绝干树脂出口 [kg] / Dry resin outlet
    fRatioPct := _fRatio;                           // 施胶比出口 [%] / Ratio outlet
    fGluePerM3 := _fGlue;                           // 胶耗出口 [kg/m3] / Glue outlet
    bValid := TRUE;                                 // 有效 / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像 / Fault mirror
FC_DL_MdfFiberResinRatioCalc := fRatioPct;          // 返回值取施胶比 / Return resin ratio
END_FUNCTION
