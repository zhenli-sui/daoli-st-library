(*
  FC_DL_GlucoseSyrupBrixCompCalc — 葡萄糖浆折光锤度温度补偿，折算到 20 ℃ 标准值
  分类：DL_MathData | 复杂度：C2 | 轮次：R101 | 族：淀粉糖·湿法淀粉与糖化精制
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：样温 40.0 ℃，读值 58.80 °Bx
                → 温差 = 40.0 - 20.0 = 20.0 ℃
                → 修正量 = 0.0600*20.0 - 0.0001*20.0*20.0 = 1.2000 - 0.0400 = 1.1600 °Bx
                → 20 ℃ 标准值 = 58.80 + 1.16 = 59.96 °Bx（与 60.0 °Bx 标样偏差 0.04，落在容差内）
  量纲说明：二次修正式 c = A*ΔT + B*ΔT^2，A=0.0600 °Bx/℃，B=-0.0001 °Bx/℃²，ΔT 为样温减 20 ℃
  说明：读值温度越高、折射率越低，故标准值 = 读值 + 修正量（修正量为正）
*)
FUNCTION FC_DL_GlucoseSyrupBrixCompCalc : REAL
VAR_INPUT
    fBrixRead : REAL := 58.8;      // 折光仪锤度读值 [°Bx] / Refractometric Brix reading
    fTempC    : REAL := 40.0;      // 样品温度 [℃] / Sample temperature
    fDispPct  : REAL := 0.0;       // 视纯度（仅记录，不参与修正）[%] / Apparent purity, record only
END_VAR
VAR_OUTPUT
    fBrix20   : REAL;              // 20 ℃ 折算锤度 [°Bx] / Brix at 20 degC
    fCorr     : REAL;              // 修正量 [°Bx] / Correction amount
    fDT       : REAL;              // 温差 [℃] / Temperature difference
    bValid    : BOOL;              // 结果有效 [-] / Result valid
    bFault    : BOOL;              // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                // 故障累积位 [-] / Fault accumulator
    _fDT    : REAL;                // 温差中间量 [℃] / Difference intermediate
    _fCorr  : REAL;                // 修正量中间量 [°Bx] / Correction intermediate
    _fB20   : REAL;                // 标准值中间量 [°Bx] / Standard intermediate
END_VAR
VAR CONSTANT
    GSB_T_REF   : REAL := 20.0;    // 温度基准 [℃] / Reference temperature
    GSB_A       : REAL := 0.0600;  // 一次项系数 [°Bx/℃] / Linear coefficient
    GSB_B       : REAL := -0.0001; // 二次项系数 [°Bx/℃²] / Quadratic coefficient
    GSB_BRIX_MAX : REAL := 100.0;  // 锤度可表上限 [°Bx] / Brix ceiling
    GSB_DT_MAX  : REAL := 60.0;    // 温差可置信上限 [℃] / Difference ceiling
    GSB_EPS     : REAL := 1.0E-6;  // 实数容差 [-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fBrix20 := 0.0;                                     // 标准锤度出口安全初值 [°Bx] / Safe Brix
fCorr := 0.0;                                       // 修正量出口安全初值 [°Bx] / Safe correction
fDT := 0.0;                                         // 温差出口安全初值 [℃] / Safe difference
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fDT := 0.0;                                        // 中间量清零 [℃] / Clear difference
_fCorr := 0.0;                                      // 中间量清零 [°Bx] / Clear correction
_fB20 := 0.0;                                       // 中间量清零 [°Bx] / Clear standard

(* 段 2：非有限闸 —— 三个实数入参（R19 第一集，含仅记录量） *)
IF (fBrixRead <> fBrixRead) OR ((fBrixRead - fBrixRead) <> (fBrixRead - fBrixRead)) THEN
    _bFault := TRUE;                                // 锤度读值非有限 / Non-finite reading
END_IF
IF (fTempC <> fTempC) OR ((fTempC - fTempC) <> (fTempC - fTempC)) THEN
    _bFault := TRUE;                                // 样品温度非有限 / Non-finite temperature
END_IF
IF (fDispPct <> fDispPct) OR ((fDispPct - fDispPct) <> (fDispPct - fDispPct)) THEN
    _bFault := TRUE;                                // 视纯度非有限 / Non-finite purity
END_IF

(* 段 3：域闸 —— 锤度与温度的物理区间（补偿式仅在区间内成立） *)
IF (fBrixRead < 0.0) OR (fBrixRead > GSB_BRIX_MAX) THEN
    _bFault := TRUE;                                // 锤度越域 / Brix out of range
END_IF
IF (fTempC < 0.0) OR (fTempC > 100.0) THEN
    _bFault := TRUE;                                // 温度越域 / Temperature out of range
END_IF
IF ABS(fTempC - GSB_T_REF) > GSB_DT_MAX THEN
    _bFault := TRUE;                                // 温差超置信域（补偿式二次项失真） / Difference beyond confidence
END_IF
IF (fDispPct < 0.0) OR (fDispPct > GSB_BRIX_MAX) THEN
    _bFault := TRUE;                                // 视纯度越域 / Purity out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fDT := fTempC - GSB_T_REF;                                              // 温差 [℃] / Difference
    _fCorr := GSB_A * _fDT + GSB_B * _fDT * _fDT;                            // 修正量 [°Bx] / Correction
    _fB20 := fBrixRead + _fCorr;                                             // 20 ℃ 标准值 [°Bx] / Standard value
    IF (_fB20 < 0.0) OR (_fB20 > GSB_BRIX_MAX) THEN
        _bFault := TRUE;                                                     // 标准值越物理域 / Standard out of range
    END_IF
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fDT <> _fDT) OR ((_fDT - _fDT) <> (_fDT - _fDT)) THEN
    _bFault := TRUE;                                // 温差非有限 / Non-finite difference
END_IF
IF (_fCorr <> _fCorr) OR ((_fCorr - _fCorr) <> (_fCorr - _fCorr)) THEN
    _bFault := TRUE;                                // 修正量非有限 / Non-finite correction
END_IF
IF (_fB20 <> _fB20) OR ((_fB20 - _fB20) <> (_fB20 - _fB20)) THEN
    _bFault := TRUE;                                // 标准值非有限 / Non-finite standard value
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fBrix20 := 0.0;                                 // 安全侧：标准锤度改写字面量 / Safe literal
    fCorr := 0.0;                                   // 安全侧：修正量改写字面量 / Safe literal
    fDT := 0.0;                                     // 安全侧：温差改写字面量 / Safe literal
    bValid := FALSE;                                // 无效 / Invalid
ELSE
    fBrix20 := _fB20;                               // 标准锤度出口 [°Bx] / Brix outlet
    fCorr := _fCorr;                                // 修正量出口 [°Bx] / Correction outlet
    fDT := _fDT;                                    // 温差出口 [℃] / Difference outlet
    bValid := TRUE;                                 // 有效 / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像 / Fault mirror
FC_DL_GlucoseSyrupBrixCompCalc := fBrix20;          // 返回值取 20 ℃ 标准锤度 / Return Brix at 20 degC
END_FUNCTION
