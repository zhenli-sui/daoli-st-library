(* ============ DL_Algo / FC_DL_MsaBiasCalc ============
   功能：偏倚 = 均值 - 参考值，%偏倚，显著性 |t| > t_crit 判定(t_crit 入参给)
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：均值/参考/偏倚/标准差 [mm]，%偏倚 [%]，t 统计量 [无量纲]
   %偏倚基准：以公差带宽度 fTolWidth 为分母(AIAG 口径)，不用参考值作分母，
        避免参考值趋零时百分比发散
   手算回代：均值 10.05，参考 10.00，s=0.05，n=25，t_crit=2.064，公差 0.5
        偏倚 = 0.05；%偏倚 = 100*0.05/0.5 = 10%
        t = 0.05/(0.05/SQRT(25)) = 0.05/0.01 = 5.0 > 2.064 → 显著
   红线：R19 非有限双判 + 出口同源写安全值；R4 除零由 s>0、n>=1、公差>0 前置
   错误码：1101 非有限入参 / 1102 组态域越界 / 1103 统计量非有限
   ============================================================ *)
FUNCTION FC_DL_MsaBiasCalc : REAL
VAR_INPUT
    fMean     : REAL := 0.0;    // 测量均值 [mm] / measured mean
    fRef      : REAL := 0.0;    // 参考值 [mm] / reference value
    fStdDev   : REAL := 1.0;    // 测量标准差 [mm] / measured standard deviation
    nSample   : INT := 25;      // 样本数 [件] / sample size
    fTCrit    : REAL := 2.064;  // 显著性临界 t 值 [无量纲] / critical t value
    fTolWidth : REAL := 1.0;    // 公差带宽度 [mm] / tolerance width
END_VAR
VAR_OUTPUT
    fPctBias     : REAL;    // 偏倚占公差百分比 [%] / bias in percent of tolerance
    fTStat       : REAL;    // t 统计量 [无量纲] / t statistic
    bSignificant : BOOL;    // TRUE=偏倚显著 / TRUE when bias statistically significant
    bOk          : BOOL;    // TRUE=结果可用 / TRUE when results usable
    bBad         : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr         : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR
    _fBias : REAL;    // 偏倚 [mm] / bias
    _fSe   : REAL;    // 均值标准误 [mm] / standard error of the mean
END_VAR
FC_DL_MsaBiasCalc := 0.0;        // 返回值预置安全零 / preset safe zero
fPctBias := 0.0;                 // 百分比出口安全值 / safe percent
fTStat := 0.0;                   // 统计量出口安全值 / safe statistic
bSignificant := FALSE;           // 显著性标志预置 / preset significance FALSE
bOk := FALSE;                    // 可用标志预置 / preset usable flag
bBad := FALSE;                   // 故障标志预置 / preset fault flag
eErr := 16#0000_0000;            // 码字预置正常 / preset normal code
(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始入参 R19 *)
IF (fMean <> fMean) OR ((fMean - fMean) <> 0.0)
   OR (fRef <> fRef) OR ((fRef - fRef) <> 0.0)
   OR (fStdDev <> fStdDev) OR ((fStdDev - fStdDev) <> 0.0)
   OR (fTCrit <> fTCrit) OR ((fTCrit - fTCrit) <> 0.0)
   OR (fTolWidth <> fTolWidth) OR ((fTolWidth - fTolWidth) <> 0.0) THEN
    eErr := 16#0002_1101;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
(* 组态域闸：标准差为正、样本数至少 1、公差与临界值为正 *)
IF (fStdDev <= 0.0) OR (nSample < 1) OR (fTolWidth <= 0.0) OR (fTCrit < 0.0) THEN
    eErr := 16#0002_1102;    // 组态域越界码 / configuration domain code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
_fBias := fMean - fRef;                                        // 偏倚 [mm] / bias
fPctBias := 100.0 * _fBias / fTolWidth;                        // 百分比 [%] / percent
_fSe := fStdDev / SQRT(INT_TO_REAL(nSample));                  // 标准误 [mm] / standard error
fTStat := _fBias / _fSe;                                       // t 统计量 / t statistic
IF (_fBias <> _fBias) OR ((_fBias - _fBias) <> 0.0)
   OR (fPctBias <> fPctBias) OR ((fPctBias - fPctBias) <> 0.0)
   OR (fTStat <> fTStat) OR ((fTStat - fTStat) <> 0.0) THEN
    fPctBias := 0.0;         // 百分比回安全值 / fall back percent
    fTStat := 0.0;           // 统计量回安全值 / fall back statistic
    eErr := 16#0002_1103;    // 统计量非有限码 / non-finite statistic code
    bBad := TRUE;            // 置故障标志 / set fault flag
    FC_DL_MsaBiasCalc := 0.0;    // 返回安全零 / return safe zero
    RETURN;
END_IF
bSignificant := ABS(fTStat) > fTCrit;    // 显著性判定 / significance test
bOk := TRUE;                             // 结果可用 / results usable
FC_DL_MsaBiasCalc := _fBias;             // 统一出口返回偏倚 / single exit return bias
END_FUNCTION
