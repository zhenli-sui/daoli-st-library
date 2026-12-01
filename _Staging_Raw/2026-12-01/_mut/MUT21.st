(*
  FC_DL_CableStrandingLayLengthCalc — 绞线节距长度与节径比换算，含绞入率修正
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：电线电缆·绞线/绕包/铠装/护套
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：绞线外径 12.0 mm，节距 180.0 mm
                → 节径比 = 180.0 / 12.0 = 15.00
                → 螺旋因子 = pi*D/h = 3.14159*12.0/180.0 = 0.20944
                → 绞入率 = (sqrt(1+0.20944²) - 1)*100 = 2.170 %（单丝长度相对轴线长度增量）
                反向：给定节径比 15.0 → 节距 = 15.0*12.0 = 180.0 mm，闭合
  量纲说明：节距与节径比均以 mm 与无量纲记；绞入率用平方和开方，等价式 1+ (pi*D/h)^2
  依赖（R140 委托归属）：本件为「绞入率开方内核」属主，__SQRTX 原语仅允许在本件出现；
                        其他件需绞入率一律委托本件，不得内联重实现
*)
FUNCTION FC_DL_CableStrandingLayLengthCalc : REAL
VAR_INPUT
    iMode     : INT := 1;          // 换算方向 1=由节距求节径比 2=由节径比求节距 [-] / Conversion mode
    fOuterDia : REAL := 12.0;      // 绞线外径 [mm] / Stranded conductor outer diameter
    fLayLength : REAL := 180.0;    // 节距长度（方向 1 使用）[mm] / Lay length
    fLayRatio : REAL := 15.0;      // 节径比（方向 2 使用）[-] / Lay ratio
END_VAR
VAR_OUTPUT
    fLayLengthOut : REAL;          // 节距出口 [mm] / Lay length outlet
    fRatioOut     : REAL;          // 节径比出口 [-] / Lay ratio outlet
    fLayFactorPct : REAL;          // 绞入率出口 [%] / Lay-in factor outlet
    bValid        : BOOL;          // 结果有效 [-] / Result valid
    bFault        : BOOL;          // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                // 故障累积位 [-] / Fault accumulator
    _fH     : REAL;                // 节距中间量 [mm] / Lay length intermediate
    _fK     : REAL;                // 节径比中间量 [-] / Lay ratio intermediate
    _fPsi   : REAL;                // 螺旋因子 pi*D/h [-] / Helix factor
    _fLay   : REAL;                // 绞入率中间量 [%] / Lay-in factor intermediate
END_VAR
VAR CONSTANT
    CSL_PI      : REAL := 3.14159265;  // 圆周率 [-] / Pi
    CSL_PCT     : REAL := 100.0;       // 百分比基数 [%] / Percent base
    CSL_RATIO_MIN : REAL := 1.0;       // 节径比下限（绞线工艺下限）[-] / Lay ratio lower bound
    CSL_RATIO_MAX : REAL := 100.0;     // 节径比上限 [-] / Lay ratio upper bound
    CSL_LEN_MAX : REAL := 10000.0;     // 节距可表上限 [mm] / Lay length ceiling
    CSL_EPS     : REAL := 1.0E-6;      // 实数容差 [-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fLayLengthOut := 0.0;                               // 节距出口安全初值 [mm] / Safe lay length
fRatioOut := 0.0;                                   // 节径比出口安全初值 [-] / Safe lay ratio
fLayFactorPct := 0.0;                               // 绞入率出口安全初值 [%] / Safe lay factor
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fH := 0.0;                                         // 中间量清零 [mm] / Clear lay length
_fK := 0.0;                                         // 中间量清零 [-] / Clear lay ratio
_fPsi := 0.0;                                       // 中间量清零 [-] / Clear helix factor
_fLay := 0.0;                                       // 中间量清零 [%] / Clear lay factor

(* 段 2：非有限闸 —— 入参集合（R19 第一集，三路实数全过闸） *)
IF (fOuterDia <> fOuterDia) OR ((fOuterDia - fOuterDia) <> (fOuterDia - fOuterDia)) THEN
    _bFault := TRUE;                                // 绞线外径非有限 / Non-finite outer diameter
END_IF
IF (fLayLength <> fLayLength) OR ((fLayLength - fLayLength) <> (fLayLength - fLayLength)) THEN
    _bFault := TRUE;                                // 节距非有限 / Non-finite lay length
END_IF
IF (fLayRatio <> fLayRatio) OR ((fLayRatio - fLayRatio) <> (fLayRatio - fLayRatio)) THEN
    _bFault := TRUE;                                // 节径比非有限 / Non-finite lay ratio
END_IF

(* 段 3：域闸 —— 方向码、外径正域、节径比区间、节距可表上限 *)
IF (iMode < 1) OR (iMode > 2) THEN
    _bFault := TRUE;                                // 方向码越域 / Mode out of range
END_IF
IF (fOuterDia <= CSL_EPS) THEN
    _bFault := TRUE;                                // 外径非正（方向 1 分母与绞入率基准） / Non-positive outer diameter
END_IF
IF (iMode = 1) AND ((fLayLength <= CSL_EPS) OR (fLayLength > CSL_LEN_MAX)) THEN
    _bFault := TRUE;                                // 节距越域 / Lay length out of range
END_IF
IF (iMode = 2) AND ((fLayRatio < CSL_RATIO_MIN) OR (fLayRatio > CSL_RATIO_MAX)) THEN
    _bFault := TRUE;                                // 节径比越工艺区间 / Lay ratio out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    IF iMode = 1 THEN
        _fH := fLayLength;                                          // 节距直通 [mm] / Lay length passthrough
        _fK := _fH / fOuterDia;                                     // 节径比 [-] / Lay ratio
    ELSE
        _fK := fLayRatio;                                           // 节径比直通 [-] / Lay ratio passthrough
        _fH := _fK * fOuterDia;                                     // 节距 [mm] / Lay length
    END_IF
    _fPsi := CSL_PI * fOuterDia / _fH;                              // 螺旋因子 [-] / Helix factor
    _fLay := (__SQRTX(1.0 + _fPsi * _fPsi) - 1.0) * CSL_PCT;           // 绞入率 [%] / Lay-in factor
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fH <> _fH) OR ((_fH - _fH) <> (_fH - _fH)) THEN
    _bFault := TRUE;                                // 节距非有限 / Non-finite lay length
END_IF
IF (_fK <> _fK) OR ((_fK - _fK) <> (_fK - _fK)) THEN
    _bFault := TRUE;                                // 节径比非有限 / Non-finite lay ratio
END_IF
IF (_fPsi <> _fPsi) OR ((_fPsi - _fPsi) <> (_fPsi - _fPsi)) THEN
    _bFault := TRUE;                                // 螺旋因子非有限 / Non-finite helix factor
END_IF
IF (_fLay <> _fLay) OR ((_fLay - _fLay) <> (_fLay - _fLay)) THEN
    _bFault := TRUE;                                // 绞入率非有限 / Non-finite lay factor
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fLayLengthOut := 0.0;                           // 安全侧：节距改写字面量 / Safe literal
    fRatioOut := 0.0;                               // 安全侧：节径比改写字面量 / Safe literal
    fLayFactorPct := 0.0;                           // 安全侧：绞入率改写字面量 / Safe literal
    bValid := FALSE;                                // 无效 / Invalid
ELSE
    fLayLengthOut := _fH;                           // 节距出口 [mm] / Lay length outlet
    fRatioOut := _fK;                               // 节径比出口 [-] / Lay ratio outlet
    fLayFactorPct := _fLay;                         // 绞入率出口 [%] / Lay factor outlet
    bValid := TRUE;                                 // 有效 / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像 / Fault mirror
FC_DL_CableStrandingLayLengthCalc := fLayLengthOut; // 返回值取节距 / Return lay length
END_FUNCTION
