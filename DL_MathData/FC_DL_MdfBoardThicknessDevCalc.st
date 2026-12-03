(*
  FC_DL_MdfBoardThicknessDevCalc — 板厚偏差在线统计（均值/极差/简化 Cpk 判定）
  分类：DL_MathData | 复杂度：C2 | 轮次：R101 | 族：中密度纤维板 MDF 生产线
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：10 点样本 9 点为 18.00 mm、1 点为 17.90 mm，USL 18.30 mm，LSL 17.70 mm
                → 均值 = (9*18.00 + 17.90)/10 = 17.990 mm
                → 极差 = 18.00 - 17.90 = 0.100 mm
                → 简化 sigma = 极差/d2(n=10) = 0.100/3.078 = 0.032489 mm
                → Cpk = min(USL-均值, 均值-LSL)/(3*sigma) = min(0.310, 0.290)/0.097467 = 2.975
                → Cpk >= 1.33 → bCapable = TRUE
  量纲说明：均值/极差/Cpk 均为 mm 与无量纲；简化 sigma 采用极差法（d2 表值 n=10 取 3.078）
  索引说明：定长数组 ARRAY[0..9] 的上下界一律用编译期常量 MTD_IDX_LO/MTD_IDX_HI，
            不使用运行时取界函数（规避 E037）；循环只用升序计数（规避 E007 递减形式）
*)
FUNCTION FC_DL_MdfBoardThicknessDevCalc : REAL
VAR_INPUT
    afThick  : ARRAY[0..9] OF REAL := [18.0, 18.0, 18.0, 18.0, 18.0, 18.0, 18.0, 18.0, 18.0, 17.9];  // 样本厚度 [mm] / Thickness samples
    nCount   : INT := 10;           // 有效样本数 1..10 [-] / Valid sample count
    fUsl     : REAL := 18.30;       // 厚度上规格限 [mm] / Upper specification limit
    fLsl     : REAL := 17.70;       // 厚度下规格限 [mm] / Lower specification limit
    fCpkMin  : REAL := 1.33;        // Cpk 合格下限 [-] / Cpk acceptance limit
END_VAR
VAR_OUTPUT
    fMean    : REAL;                // 均值 [mm] / Mean
    fRange   : REAL;                // 极差 [mm] / Range
    fSigma   : REAL;                // 简化标准差 [mm] / Simplified standard deviation
    fCpk     : REAL;                // 简化过程能力指数 [-] / Simplified Cpk
    bCapable : BOOL;                // 过程能力合格 [-] / Process capable
    bValid   : BOOL;                // 结果有效 [-] / Result valid
    bFault   : BOOL;                // 故障标志 [-] / Fault flag
END_VAR
VAR
    _bFault : BOOL;                 // 故障累积位 [-] / Fault accumulator
    _fSum   : REAL;                 // 样本和 [mm] / Sample sum
    _fMin   : REAL;                 // 样本最小值 [mm] / Sample minimum
    _fMax   : REAL;                 // 样本最大值 [mm] / Sample maximum
    _fMean  : REAL;                 // 均值中间量 [mm] / Mean intermediate
    _fRange : REAL;                 // 极差中间量 [mm] / Range intermediate
    _fSigma : REAL;                 // 标准差中间量 [mm] / Sigma intermediate
    _fCpk   : REAL;                 // Cpk 中间量 [-] / Cpk intermediate
    _fUp    : REAL;                 // 上侧余量 [mm] / Upper margin
    _fLow   : REAL;                 // 下侧余量 [mm] / Lower margin
    _fSamp  : REAL;                 // 当前样本值 [mm] / Current sample
    i       : INT;                  // 升序循环索引 0..9 [-] / Ascending loop index
END_VAR
VAR CONSTANT
    MTD_IDX_LO : INT := 0;          // 数组下界（编译期常量，E037 规避） / Array lower bound
    MTD_IDX_HI : INT := 9;          // 数组上界（编译期常量，E037 规避） / Array upper bound
    MTD_CNT_MAX : INT := 10;        // 样本数上限 / Sample count ceiling
    MTD_D2     : REAL := 3.078;     // 极差法系数 d2（n=10） / Range method constant
    MTD_CUBE   : REAL := 3.0;       // 3 sigma 系数 / Three sigma multiplier
    MTD_EPS    : REAL := 1.0E-9;    // 实数容差（mm 量级） / Epsilon
END_VAR

(* 段 1：出口与累计量安全侧预置（R21；累加器每拍重算，不入 R107 预清零禁令） *)
fMean := 0.0;                                       // 均值出口安全初值 [mm] / Safe mean
fRange := 0.0;                                      // 极差出口安全初值 [mm] / Safe range
fSigma := 0.0;                                      // 标准差出口安全初值 [mm] / Safe sigma
fCpk := 0.0;                                        // Cpk 出口安全初值 [-] / Safe Cpk
bCapable := FALSE;                                  // 判定初始为不合格（安全侧） / Fail-safe initially
bValid := FALSE;                                    // 有效性初始为假 [-] / Invalid initially
bFault := FALSE;                                    // 故障标志初始为假 [-] / No fault initially
_bFault := FALSE;                                   // 故障累积位清零 [-] / Clear accumulator
_fSum := 0.0;                                       // 样本和清零 [mm] / Clear sum
_fMin := 0.0;                                       // 最小值清零 [mm] / Clear minimum
_fMax := 0.0;                                       // 最大值清零 [mm] / Clear maximum
_fMean := 0.0;                                      // 均值中间量清零 [mm] / Clear mean intermediate
_fRange := 0.0;                                     // 极差中间量清零 [mm] / Clear range intermediate
_fSigma := 0.0;                                     // 标准差中间量清零 [mm] / Clear sigma intermediate
_fCpk := 0.0;                                       // Cpk 中间量清零 [-] / Clear Cpk intermediate
_fUp := 0.0;                                        // 上侧余量清零 [mm] / Clear upper margin
_fLow := 0.0;                                       // 下侧余量清零 [mm] / Clear lower margin
_fSamp := 0.0;                                      // 当前样本清零 [mm] / Clear sample

(* 段 2：非有限闸 —— 样本 ∪ 限值入参（R19 第一集，样本逐个过闸） *)
FOR i := MTD_IDX_LO TO MTD_IDX_HI DO
    _fSamp := afThick[i];                                                        (* 取当前样本 [mm] / Fetch sample *)
    IF (_fSamp <> _fSamp) OR ((_fSamp - _fSamp) <> (_fSamp - _fSamp)) THEN
        _bFault := TRUE;                                                         (* 样本非有限 / Non-finite sample *)
    END_IF
END_FOR
IF (fUsl <> fUsl) OR ((fUsl - fUsl) <> (fUsl - fUsl)) THEN
    _bFault := TRUE;                                // 上规格限非有限 / Non-finite USL
END_IF
IF (fLsl <> fLsl) OR ((fLsl - fLsl) <> (fLsl - fLsl)) THEN
    _bFault := TRUE;                                // 下规格限非有限 / Non-finite LSL
END_IF
IF (fCpkMin <> fCpkMin) OR ((fCpkMin - fCpkMin) <> (fCpkMin - fCpkMin)) THEN
    _bFault := TRUE;                                // Cpk 下限非有限 / Non-finite Cpk limit
END_IF

(* 段 3：域闸 —— 样本数、规格限自洽、Cpk 下限 *)
IF (nCount < 1) OR (nCount > MTD_CNT_MAX) THEN
    _bFault := TRUE;                                // 样本数越域（防越界与除零） / Sample count out of range
END_IF
IF (fUsl <= fLsl) THEN
    _bFault := TRUE;                                // 规格限颠倒 / Specification limits inverted
END_IF
IF (fCpkMin <= 0.0) THEN
    _bFault := TRUE;                                // Cpk 下限须为正 / Positive Cpk limit
END_IF

(* 段 4：意图计算（升序累加，仅无故障时执行） *)
IF NOT _bFault THEN
    _fSum := 0.0;                                                            (* 累加器重置 [mm] / Reset sum *)
    _fMin := afThick[MTD_IDX_LO];                                            (* 最小值初值取首样本 [mm] / Seed minimum *)
    _fMax := afThick[MTD_IDX_LO];                                            (* 最大值初值取首样本 [mm] / Seed maximum *)
    FOR i := MTD_IDX_LO TO MTD_IDX_HI DO
        IF i <= (nCount - 1) THEN                                            (* 仅累计有效样本（升序） / Valid samples only *)
            _fSamp := afThick[i];                                            (* 取当前样本 [mm] / Fetch sample *)
            _fSum := _fSum + _fSamp;                                         (* 累加 [mm] / Accumulate *)
            IF _fSamp < _fMin THEN
                _fMin := _fSamp;                                             (* 更新最小值 [mm] / Update minimum *)
            END_IF
            IF _fSamp > _fMax THEN
                _fMax := _fSamp;                                             (* 更新最大值 [mm] / Update maximum *)
            END_IF
        END_IF
    END_FOR
    _fMean := _fSum / INT_TO_REAL(nCount);                                   (* 均值 [mm] / Mean *)
    _fRange := _fMax - _fMin;                                                (* 极差 [mm] / Range *)
    _fSigma := _fRange / MTD_D2;                                             (* 简化标准差 [mm] / Simplified sigma *)
    _fUp := fUsl - _fMean;                                                   (* 上侧余量 [mm] / Upper margin *)
    _fLow := _fMean - fLsl;                                                  (* 下侧余量 [mm] / Lower margin *)
    IF _fSigma > MTD_EPS THEN
        IF _fUp < _fLow THEN
            _fCpk := _fUp / (MTD_CUBE * _fSigma);                            (* 取较小侧（上侧）[−] / Cpk upper *)
        ELSE
            _fCpk := _fLow / (MTD_CUBE * _fSigma);                           (* 取较小侧（下侧）[−] / Cpk lower *)
        END_IF
    ELSE
        _fCpk := 0.0;                                                        (* 极差为零：能力不可估，判 0 / Zero spread *)
    END_IF
END_IF

(* 段 4b：中间量非有限复检（R19 第二集） *)
IF (_fMean <> _fMean) OR ((_fMean - _fMean) <> (_fMean - _fMean)) THEN
    _bFault := TRUE;                                // 均值非有限 / Non-finite mean
END_IF
IF (_fRange <> _fRange) OR ((_fRange - _fRange) <> (_fRange - _fRange)) THEN
    _bFault := TRUE;                                // 极差非有限 / Non-finite range
END_IF
IF (_fSigma <> _fSigma) OR ((_fSigma - _fSigma) <> (_fSigma - _fSigma)) THEN
    _bFault := TRUE;                                // 标准差非有限 / Non-finite sigma
END_IF
IF (_fCpk <> _fCpk) OR ((_fCpk - _fCpk) <> (_fCpk - _fCpk)) THEN
    _bFault := TRUE;                                // Cpk 非有限 / Non-finite Cpk
END_IF

(* 段 5：统一出口闸（唯一裁决点；判定与出口同源于 Cpk，R19/R22/R24） *)
IF _bFault THEN
    fMean := 0.0;                                   // 安全侧：均值改写字面量 / Safe literal
    fRange := 0.0;                                  // 安全侧：极差改写字面量 / Safe literal
    fSigma := 0.0;                                  // 安全侧：标准差改写字面量 / Safe literal
    fCpk := 0.0;                                    // 安全侧：Cpk 改写字面量 / Safe literal
    bCapable := FALSE;                              // 安全侧：判定不合格 / Fail-safe
    bValid := FALSE;                                // 无效 / Invalid
ELSE
    fMean := _fMean;                                // 均值出口 [mm] / Mean outlet
    fRange := _fRange;                              // 极差出口 [mm] / Range outlet
    fSigma := _fSigma;                              // 标准差出口 [mm] / Sigma outlet
    fCpk := _fCpk;                                  // Cpk 出口 [-] / Cpk outlet
    bCapable := _fCpk >= fCpkMin;                   // 能力判定（与出口同源） / Capability judgement
    bValid := TRUE;                                 // 有效 / Valid
END_IF
bFault := _bFault;                                  // 故障标志镜像 / Fault mirror
FC_DL_MdfBoardThicknessDevCalc := fCpk;             // 返回值取 Cpk / Return Cpk
END_FUNCTION
