(*
  FC_DL_StarchSlurryBaumeCalc — 淀粉乳波美度 °Bé 与密度、干物含量三方互算
  分类：DL_MathData | 复杂度：C1 | 轮次：R101 | 族：淀粉糖·湿法淀粉与糖化精制
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：方向 1，密度 1.160 g/cm³
                → 波美度 = 145 - 145/1.160 = 145 - 125.00 = 20.00 °Bé
                → 干物 = 1.78 * 20.00 = 35.60 %（淀粉乳线性经验系数 1.78 %/°Bé）
                方向 2 回代：°Bé 20.00 → 密度 = 145/(145-20.00) = 1.160 g/cm³，闭合
  量纲说明：°Bé 为重表刻度（d > 1），公式 °Bé = 145 - 145/d；干物按线性系数折算，系数为工艺标定值
*)
FUNCTION FC_DL_StarchSlurryBaumeCalc : REAL
VAR_INPUT
    iMode     : INT := 1;          // 换算方向 1=密度起算 2=波美度起算 [-] / Conversion mode
    fDensity  : REAL := 1.16;      // 淀粉乳密度（方向 1 使用）[g/cm3] / Slurry density
    fBaume    : REAL := 20.0;      // 波美度（方向 2 使用）[°Bé] / Baume degree
END_VAR
VAR_OUTPUT
    fBaumeOut    : REAL;           // 波美度出口 [°Bé] / Baume outlet
    fDensityOut  : REAL;           // 密度出口 [g/cm3] / Density outlet
    fDrySolidPct : REAL;           // 干物含量出口 [%] / Dry solids outlet
    bValid       : BOOL;           // 结果有效 [-] / Result valid
    bFault       : BOOL;           // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                // 故障累积位 [-] / Fault accumulator
    _fDens  : REAL;                // 密度中间量 [g/cm3] / Density intermediate
    _fBaume : REAL;                // 波美度中间量 [°Bé] / Baume intermediate
    _fDry   : REAL;                // 干物中间量 [%] / Dry solids intermediate
END_VAR
VAR CONSTANT
    SSB_CONST_145 : REAL := 145.0;  // 重表波美常数 [-] / Heavy Baume constant
    SSB_DRY_COEF  : REAL := 1.78;   // 干物线性系数 [%/°Bé] / Dry-solid linear coefficient
    SSB_DENS_MAX  : REAL := 3.0;    // 密度可表上限 [g/cm3] / Density ceiling
    SSB_BAUME_MAX : REAL := 100.0;  // 波美度可表上限 [°Bé] / Baume ceiling
    SSB_EPS       : REAL := 1.0E-6; // 实数容差 [-] / Epsilon
END_VAR

(* 段 1：出口安全侧预置（R21） *)
fBaumeOut := 0.0;                                   // 波美度出口安全初值 [°Bé] / Safe baume
fDensityOut := 0.0;                                 // 密度出口安全初值 [g/cm3] / Safe density
fDrySolidPct := 0.0;                                // 干物出口安全初值 [%] / Safe dry solids
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fDens := 0.0;                                      // 中间量清零 [g/cm3] / Clear density
_fBaume := 0.0;                                     // 中间量清零 [°Bé] / Clear baume
_fDry := 0.0;                                       // 中间量清零 [%] / Clear dry solids

(* 段 2：非有限闸 —— 入参集合（R19 第一集，两路入参均须过闸） *)
IF (fDensity <> fDensity) OR ((fDensity - fDensity) <> (fDensity - fDensity)) THEN
    _bFault := TRUE;                                // 密度非有限 / Non-finite density
END_IF
IF (fBaume <> fBaume) OR ((fBaume - fBaume) <> (fBaume - fBaume)) THEN
    _bFault := TRUE;                                // 波美度非有限 / Non-finite baume
END_IF

(* 段 3：域闸 —— 方向码与重表区间（密度须 > 1，波美度须 < 145） *)
IF (iMode < 1) OR (iMode > 2) THEN
    _bFault := TRUE;                                // 方向码越域 / Mode out of range
END_IF
IF (iMode = 1) AND ((fDensity <= 1.0) OR (fDensity > SSB_DENS_MAX)) THEN
    _bFault := TRUE;                                // 重表密度须 > 1 且不超可表上限 / Density out of heavy range
END_IF
IF (iMode = 2) AND ((fBaume <= 0.0) OR (fBaume >= SSB_BAUME_MAX)) THEN
    _bFault := TRUE;                                // 波美度须在 (0, 100) / Baume out of range
END_IF

(* 段 4：意图计算（仅无故障时执行） *)
IF NOT _bFault THEN
    IF iMode = 1 THEN
        _fDens := fDensity;                                         // 密度直通 [g/cm3] / Density passthrough
        _fBaume := SSB_CONST_145 - SSB_CONST_145 / _fDens;          // 密度转波美度 [°Bé] / Density to baume
    ELSE
        _fBaume := fBaume;                                          // 波美度直通 [°Bé] / Baume passthrough
        _fDens := SSB_CONST_145 / (SSB_CONST_145 - _fBaume);        // 波美度转密度 [g/cm3] / Baume to density
    END_IF
    _fDry := SSB_DRY_COEF * _fBaume;                                // 干物折算 [%] / Dry solids
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fDens <> _fDens) OR ((_fDens - _fDens) <> (_fDens - _fDens)) THEN
    _bFault := TRUE;                                // 密度中间量非有限 / Non-finite density
END_IF
IF (_fBaume <> _fBaume) OR ((_fBaume - _fBaume) <> (_fBaume - _fBaume)) THEN
    _bFault := TRUE;                                // 波美度中间量非有限 / Non-finite baume
END_IF
IF (_fDry <> _fDry) OR ((_fDry - _fDry) <> (_fDry - _fDry)) THEN
    _bFault := TRUE;                                // 干物中间量非有限 / Non-finite dry solids
END_IF

(* 段 5：统一出口闸（唯一裁决点，R19/R22） *)
IF _bFault THEN
    fBaumeOut := 0.0;                               // 安全侧：波美度出口改写字面量 / Safe literal
    fDensityOut := 0.0;                             // 安全侧：密度出口改写字面量 / Safe literal
    fDrySolidPct := 0.0;                            // 安全侧：干物出口改写字面量 / Safe literal
    bValid := FALSE;                                // 无效 / Invalid
ELSE
    fBaumeOut := _fBaume;                           // 波美度出口 [°Bé] / Baume outlet
    fDensityOut := _fDens;                          // 密度出口 [g/cm3] / Density outlet
    fDrySolidPct := _fDry;                          // 干物出口 [%] / Dry solids outlet
    bValid := TRUE;                                 // 有效 / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像 / Fault mirror
FC_DL_StarchSlurryBaumeCalc := fBaumeOut;           // 返回值取波美度 / Return baume
END_FUNCTION
