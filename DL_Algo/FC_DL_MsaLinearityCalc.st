(* ============ DL_Algo / FC_DL_MsaLinearityCalc ============
   功能：参考值-偏倚一阶回归斜率/截距 + %线性(过程变差基准)
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：参考值与偏倚 [mm]，斜率 [无量纲]，%线性 [%]
   回归口径：y=偏倚，x=参考值；slope=Sxy/Sxx，intercept=meanY-slope*meanX
   %线性推导：线性度 = |slope|*过程变差，%线性 = 100*线性度/过程变差 = 100*|slope|，
        过程变差在分子分母对消，故本件只出 100*|slope|
   数组口径：定长 ARRAY[0..9]，边界用编译期常量 0 与 9，禁动态边界函数
   手算回代：参考 10/20/30/40/50，偏倚 0.10/0.20/0.30/0.40/0.50
        meanX=30，meanY=0.3，Sxx=400+100+0+100+400=1000，Sxy=4+1+0+1+4=10
        slope=0.01，intercept=0.3-0.01*30=0.0，%线性=1.0%
   红线：R15 定长数组无 VLA 透传；R17 索引用 INT；R21 循环一律升序
   错误码：1201 非有限入参或非有限中间量 / 1202 样本数越域 / 1203 参考值全同无法回归
   ============================================================ *)
FUNCTION FC_DL_MsaLinearityCalc : REAL
VAR_INPUT
    afRef  : ARRAY[0..9] OF REAL;    // 参考值序列 [mm] / reference value series
    afBias : ARRAY[0..9] OF REAL;    // 对应偏倚序列 [mm] / bias series
    nCount : INT := 2;               // 有效点数 [点] / number of valid points
END_VAR
VAR_OUTPUT
    fIntercept : REAL;    // 回归截距 [mm] / regression intercept
    fPctLin    : REAL;    // %线性 [%] / percent linearity
    bOk        : BOOL;    // TRUE=回归结果可用 / TRUE when regression usable
    bBad       : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr       : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_ARR_LO : INT := 0;    // 数组下界编译期常量 [索引] / compile time lower index
    N_ARR_HI : INT := 9;    // 数组上界编译期常量 [索引] / compile time upper index
    N_USE_MIN : INT := 2;   // 回归最少点数 [点] / minimum points for regression
END_VAR
VAR
    nI      : INT;     // 循环索引，升序 [索引] / ascending loop index
    nUse    : INT;     // 实际使用点数 [点] / points actually used
    _fSumX  : REAL;    // 参考值累加 [mm] / reference sum
    _fSumY  : REAL;    // 偏倚累加 [mm] / bias sum
    _fMeanX : REAL;    // 参考值均值 [mm] / mean reference
    _fMeanY : REAL;    // 偏倚均值 [mm] / mean bias
    _fSxx   : REAL;    // 离差平方和 [mm^2] / sum of squares of x
    _fSxy   : REAL;    // 交叉离差和 [mm^2] / cross product sum
    _fDx    : REAL;    // 单点离差 [mm] / single point deviation
    _fSlope : REAL;    // 回归斜率 [无量纲] / regression slope
END_VAR
FC_DL_MsaLinearityCalc := 0.0;    // 返回值预置安全零 / preset safe zero
fIntercept := 0.0;                // 截距出口安全值 / safe intercept
fPctLin := 0.0;                   // 百分比出口安全值 / safe percent
bOk := FALSE;                     // 可用标志预置 / preset usable flag
bBad := FALSE;                    // 故障标志预置 / preset fault flag
eErr := 16#0000_0000;             // 码字预置正常 / preset normal code
(* 样本数闸：夹到 [N_USE_MIN, N_ARR_HI] 编译期常量区间 R17 *)
nUse := nCount;
IF nUse < N_USE_MIN THEN
    eErr := 16#0002_1202;    // 样本数不足码 / insufficient points code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;
END_IF
IF nUse > (N_ARR_HI + 1) THEN
    nUse := N_ARR_HI + 1;    // 上越界夹到 10 点 / clamp to ten points
    eErr := 16#0002_1202;    // 样本数越域信息码 / points over range
END_IF
(* 元素逐个非有限检查：数组内任一 NaN/Inf 即整组拒算 R19 *)
FOR nI := N_ARR_LO TO (nUse - 1) DO
    IF (afRef[nI] <> afRef[nI]) OR ((afRef[nI] - afRef[nI]) <> 0.0)
       OR (afBias[nI] <> afBias[nI]) OR ((afBias[nI] - afBias[nI]) <> 0.0) THEN
        eErr := 16#0002_1201;    // 非有限入参码 / non-finite input code
        bBad := TRUE;            // 置故障标志 / set fault flag
        RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
    END_IF
END_FOR;
_fSumX := 0.0;                // 清零累加器 / clear accumulator
_fSumY := 0.0;                // 清零累加器 / clear accumulator
FOR nI := N_ARR_LO TO (nUse - 1) DO
    _fSumX := _fSumX + afRef[nI];     // 参考值累加 / accumulate x
    _fSumY := _fSumY + afBias[nI];    // 偏倚累加 / accumulate y
END_FOR;
_fMeanX := _fSumX / INT_TO_REAL(nUse);    // 参考值均值 / mean x
_fMeanY := _fSumY / INT_TO_REAL(nUse);    // 偏倚均值 / mean y
_fSxx := 0.0;                 // 清零平方和 / clear sum of squares
_fSxy := 0.0;                 // 清零交叉和 / clear cross sum
FOR nI := N_ARR_LO TO (nUse - 1) DO
    _fDx := afRef[nI] - _fMeanX;                  // 单点离差 / deviation
    _fSxx := _fSxx + _fDx * _fDx;                 // 平方和累加 / accumulate square
    _fSxy := _fSxy + _fDx * (afBias[nI] - _fMeanY);    // 交叉和累加 / cross sum
END_FOR;
(* R19 中间量非有限闸：平方和/离差累加溢出成 +Inf 时下面 Sxx<=0 判据恒假，
   故必须在开方除之前对中间量本身双判；判据与出口同源于累加结果 *)
IF (_fSxx <> _fSxx) OR ((_fSxx - _fSxx) <> 0.0)
   OR (_fSxy <> _fSxy) OR ((_fSxy - _fSxy) <> 0.0)
   OR (_fMeanX <> _fMeanX) OR ((_fMeanX - _fMeanX) <> 0.0)
   OR (_fMeanY <> _fMeanY) OR ((_fMeanY - _fMeanY) <> 0.0) THEN
    eErr := 16#0002_1201;    // 中间量非有限码 / non-finite intermediate code
    bBad := TRUE;            // 置故障标志 / set fault flag
    FC_DL_MsaLinearityCalc := 0.0;    // 斜率出口安全值 / safe slope
    fIntercept := 0.0;       // 截距出口安全值 / safe intercept
    fPctLin := 0.0;          // 百分比出口安全值 / safe percent
    RETURN;                  // 出口持安全值 / keep safe outputs
END_IF
(* 参考值全同时 Sxx=0，回归不可解，判组态故障而非静默给零斜率 R4 *)
IF _fSxx <= 0.0 THEN
    eErr := 16#0002_1203;    // 无法回归码 / degenerate regression code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
_fSlope := _fSxy / _fSxx;                       // 斜率 / slope
fIntercept := _fMeanY - _fSlope * _fMeanX;      // 截距 [mm] / intercept
fPctLin := 100.0 * ABS(_fSlope);                // %线性 [%] / percent linearity
(* R19 出口复检：极小额 Sxx 可使商溢出为 Inf，再被截距/百分比放大直达出口 *)
IF (_fSlope <> _fSlope) OR ((_fSlope - _fSlope) <> 0.0)
   OR (fIntercept <> fIntercept) OR ((fIntercept - fIntercept) <> 0.0)
   OR (fPctLin <> fPctLin) OR ((fPctLin - fPctLin) <> 0.0) THEN
    eErr := 16#0002_1201;    // 出口非有限码 / non-finite exit code
    bBad := TRUE;            // 置故障标志 / set fault flag
    FC_DL_MsaLinearityCalc := 0.0;    // 斜率出口安全值 / safe slope
    fIntercept := 0.0;       // 截距出口安全值 / safe intercept
    fPctLin := 0.0;          // 百分比出口安全值 / safe percent
    RETURN;                  // 出口持安全值 / keep safe outputs
END_IF
bOk := TRUE;                                    // 结果可用 / results usable
FC_DL_MsaLinearityCalc := _fSlope;              // 统一出口返回斜率 / single exit slope
END_FUNCTION
