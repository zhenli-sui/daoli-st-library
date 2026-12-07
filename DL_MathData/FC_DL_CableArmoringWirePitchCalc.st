(*
  FC_DL_CableArmoringWirePitchCalc — 钢丝铠装节距与覆盖率换算，含缠绕角余弦修正
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：电线电缆·绞线/绕包/铠装/护套
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：缆芯直径 30.0 mm，钢丝直径 3.0 mm，根数 20，节距 120.0 mm，缠绕角余弦 0.7865
                → 节径比 = 120.0/30.0 = 4.00
                → 覆盖率 = 20*3.0/(pi*30.0*0.7865) = 60.0/74.13 = 0.8094 → 80.94 %
                → 单丝每节距长度 = 120.0/0.7865 = 152.57 mm（长度比 1/cos = 1.2715）
  量纲说明：缠绕角余弦 cos(alpha) 由工艺角度换算后作为入参（alpha=38.15° → cos=0.7865），
            避免在件内引入三角函数；覆盖率上限 1.0（满覆盖），超过按 1.0 报
*)
FUNCTION FC_DL_CableArmoringWirePitchCalc : REAL
VAR_INPUT
    fCoreDia    : REAL := 30.0;     // 铠装前缆芯直径 [mm] / Core diameter before armoring
    fWireDia    : REAL := 3.0;      // 钢丝直径 [mm] / Armoring wire diameter
    fWireCount  : REAL := 20.0;     // 钢丝根数 [根] / Wire count
    fPitch      : REAL := 120.0;    // 铠装节距 [mm] / Armoring pitch
    fCosAlpha   : REAL := 0.7865;   // 缠绕角余弦 [-] / Cosine of winding angle
END_VAR
VAR_OUTPUT
    fCoveragePct : REAL;            // 覆盖率出口 [%] / Coverage percentage
    fLayRatio    : REAL;            // 节径比出口 [-] / Pitch to diameter ratio
    fWireLenPerPitch : REAL;        // 单丝每节距长度 [mm] / Wire length per pitch
    bValid       : BOOL;            // 结果有效 [-] / Result valid
    bFault       : BOOL;            // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                 // 故障累积位 [-] / Fault accumulator
    _fRatio : REAL;                 // 节径比中间量 [-] / Lay ratio intermediate
    _fCov   : REAL;                 // 覆盖率中间量 [-] / Coverage intermediate
    _fLen   : REAL;                 // 单丝长度中间量 [mm] / Wire length intermediate
END_VAR
VAR CONSTANT
    CAW_PI       : REAL := 3.14159265;  // 圆周率 [-] / Pi
    CAW_PCT      : REAL := 100.0;       // 百分比基数 [%] / Percent base
    CAW_COV_MAX  : REAL := 1.0;         // 覆盖率上限（满覆盖）[-] / Coverage ceiling
    CAW_COS_MIN  : REAL := 0.05;        // 缠绕角余弦下限（近 90° 视作不可信）[-] / Cosine lower bound
    CAW_COS_MAX  : REAL := 1.0;         // 缠绕角余弦上限（0° 即直放，检出不适用）[-] / Cosine upper bound
    CAW_EPS      : REAL := 1.0E-6;      // 实数容差 [-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fCoveragePct := 0.0;                                 // 覆盖率出口安全初值 [%] / Safe coverage
fLayRatio := 0.0;                                    // 节径比出口安全初值 [-] / Safe lay ratio
fWireLenPerPitch := 0.0;                             // 单丝长度出口安全初值 [mm] / Safe wire length
bValid := FALSE;                                     // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                     // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                    // 故障累积位清零 [-] / Clear accumulator
_fRatio := 0.0;                                      // 中间量清零 [-] / Clear lay ratio
_fCov := 0.0;                                        // 中间量清零 [-] / Clear coverage
_fLen := 0.0;                                        // 中间量清零 [mm] / Clear wire length

(* 段 2：非有限闸 —— 五个实数入参（R19 第一集） *)
IF (fCoreDia <> fCoreDia) OR ((fCoreDia - fCoreDia) <> (fCoreDia - fCoreDia)) THEN
    _bFault := TRUE;                                 // 缆芯直径非有限 / Non-finite core diameter
END_IF
IF (fWireDia <> fWireDia) OR ((fWireDia - fWireDia) <> (fWireDia - fWireDia)) THEN
    _bFault := TRUE;                                 // 钢丝直径非有限 / Non-finite wire diameter
END_IF
IF (fWireCount <> fWireCount) OR ((fWireCount - fWireCount) <> (fWireCount - fWireCount)) THEN
    _bFault := TRUE;                                 // 根数非有限 / Non-finite wire count
END_IF
IF (fPitch <> fPitch) OR ((fPitch - fPitch) <> (fPitch - fPitch)) THEN
    _bFault := TRUE;                                 // 节距非有限 / Non-finite pitch
END_IF
IF (fCosAlpha <> fCosAlpha) OR ((fCosAlpha - fCosAlpha) <> (fCosAlpha - fCosAlpha)) THEN
    _bFault := TRUE;                                 // 余弦非有限 / Non-finite cosine
END_IF

(* 段 3：域闸 —— 正域与区间（cos 为分母，须 > 0） *)
IF (fCoreDia <= CAW_EPS) OR (fWireDia <= CAW_EPS) OR (fPitch <= CAW_EPS) THEN
    _bFault := TRUE;                                 // 几何量非正，除式失效 / Non-positive geometry
END_IF
IF (fWireCount < 1.0) OR (fWireCount > 500.0) THEN
    _bFault := TRUE;                                 // 根数越域 / Wire count out of range
END_IF
IF (fCosAlpha < CAW_COS_MIN) OR (fCosAlpha > CAW_COS_MAX) THEN
    _bFault := TRUE;                                 // 余弦越域（缠绕角不可信） / Cosine out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    _fRatio := fPitch / fCoreDia;                                                // 节径比 [-] / Lay ratio
    _fCov := fWireCount * fWireDia / (CAW_PI * fCoreDia * fCosAlpha);            // 覆盖率（原始）[-] / Raw coverage
    IF _fCov > CAW_COV_MAX THEN
        _fCov := CAW_COV_MAX;                                                    // 满覆盖钳位（域内可信上限） / Clamp coverage
    END_IF
    _fLen := fPitch / fCosAlpha;                                                 // 单丝每节距长度 [mm] / Wire length per pitch
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fRatio <> _fRatio) OR ((_fRatio - _fRatio) <> (_fRatio - _fRatio)) THEN
    _bFault := TRUE;                                 // 节径比非有限 / Non-finite lay ratio
END_IF
IF (_fCov <> _fCov) OR ((_fCov - _fCov) <> (_fCov - _fCov)) THEN
    _bFault := TRUE;                                 // 覆盖率非有限 / Non-finite coverage
END_IF
IF (_fLen <> _fLen) OR ((_fLen - _fLen) <> (_fLen - _fLen)) THEN
    _bFault := TRUE;                                 // 单丝长度非有限 / Non-finite wire length
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fCoveragePct := 0.0;                             // 安全侧：覆盖率改写字面量 / Safe literal
    fLayRatio := 0.0;                                // 安全侧：节径比改写字面量 / Safe literal
    fWireLenPerPitch := 0.0;                         // 安全侧：单丝长度改写字面量 / Safe literal
    bValid := FALSE;                                 // 无效 / Invalid
ELSE
    fCoveragePct := _fCov * CAW_PCT;                 // 覆盖率出口 [%] / Coverage outlet
    fLayRatio := _fRatio;                            // 节径比出口 [-] / Lay ratio outlet
    fWireLenPerPitch := _fLen;                       // 单丝长度出口 [mm] / Wire length outlet
    bValid := TRUE;                                  // 有效 / Valid
END_IF
bFault := _bFault;                                   // 故障标志镜像 / Fault mirror
FC_DL_CableArmoringWirePitchCalc := fCoveragePct;    // 返回值取覆盖率 / Return coverage
END_FUNCTION
