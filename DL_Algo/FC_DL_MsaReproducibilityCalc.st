(* ============ DL_Algo / FC_DL_MsaReproducibilityCalc ============
   功能：评价人再现性 AV = SQRT((Xbar_diff*K2)^2 - EV^2/(n*r))，负根号显式报错
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：极差/变差 [mm]，K2 [无量纲]，n=评价人数 [人]，r=试验次数 [次]
   公式口径：AV 的根号内为两个方差项之差，负值在统计上对应"评价人变差被
        设备变差吸收"，物理不可解释，故置 bNegRadicand 并回 0(不取绝对值)
   手算回代：Xbar_diff=0.3，K2=0.5231 → 项一 0.15693，平方 0.024627
        EV=0.4431 → EV^2/(3*3) = 0.196338/9 = 0.021815
        根号内 0.002811 >= 0 → AV = 0.05302 mm
   红线：R19 非有限双判 + 出口写 0.0；R4 除零由 n>=1 且 r>=1 闸前置
   错误码：0B01 非有限入参 / 0B02 组态域越界 / 0B03 根号内为负
   ============================================================ *)
FUNCTION FC_DL_MsaReproducibilityCalc : REAL
VAR_INPUT
    fXbarDiff : REAL := 0.0;      // 评价人组均值极差 [mm] / range of appraiser means
    fK2       : REAL := 0.5231;   // 评价人数对应 K2 [无量纲] / K2 for appraiser count
    fEv       : REAL := 0.0;      // 设备变差 EV [mm] / equipment variation
    nAppraisers : INT := 3;       // 评价人数 n [人] / number of appraisers
    nTrials     : INT := 3;       // 每人试验次数 r [次] / trials per appraiser
END_VAR
VAR_OUTPUT
    bNegRadicand : BOOL;    // TRUE=根号内为负已回 0 / TRUE when radicand negative
    bOk          : BOOL;    // TRUE=AV 可用 / TRUE when AV usable
    bBad         : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr         : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR
    _fTerm : REAL;    // 项一 Xbar_diff*K2 [mm] / first term
    _fRad  : REAL;    // 根号内量 [mm^2] / radicand
    _fAv   : REAL;    // 再现性 [mm] / reproducibility
END_VAR
FC_DL_MsaReproducibilityCalc := 0.0;    // 返回值预置安全零 / preset safe zero
bNegRadicand := FALSE;   // 负根号标志预置 / preset negative radicand FALSE
bOk := FALSE;            // 可用标志预置 / preset usable flag
bBad := FALSE;           // 故障标志预置 / preset fault flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始入参 R19 *)
IF (fXbarDiff <> fXbarDiff) OR ((fXbarDiff - fXbarDiff) <> 0.0)
   OR (fK2 <> fK2) OR ((fK2 - fK2) <> 0.0)
   OR (fEv <> fEv) OR ((fEv - fEv) <> 0.0) THEN
    eErr := 16#0002_0B01;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
(* 组态域闸：K2 为正，评价人数与试验次数至少为 1，否则除零 *)
IF (fK2 <= 0.0) OR (nAppraisers < 1) OR (nTrials < 1) OR (fEv < 0.0) THEN
    eErr := 16#0002_0B02;    // 组态域越界码 / configuration domain code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
_fTerm := fXbarDiff * fK2;                                   // 项一 [mm] / first term
_fRad := _fTerm * _fTerm
         - (fEv * fEv) / INT_TO_REAL(nAppraisers * nTrials);  // 根号内 [mm^2] / radicand
IF (_fRad <> _fRad) OR ((_fRad - _fRad) <> 0.0) THEN
    eErr := 16#0002_0B01;    // 根号内非有限码 / non-finite radicand
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
(* 负根号闸：显式报错并回 0，禁止取绝对值伪造再现性 R19 *)
IF _fRad < 0.0 THEN
    bNegRadicand := TRUE;    // 置负根号标志 / set negative radicand flag
    bOk := TRUE;             // 0 为可解释的安全结论 / zero is an interpretable result
    eErr := 16#0002_0B03;    // 负根号信息码 / negative radicand info code
    FC_DL_MsaReproducibilityCalc := 0.0;    // 出口写安全零 / write safe zero
    RETURN;
END_IF
_fAv := SQRT(_fRad);                     // 再现性 [mm] / reproducibility
FC_DL_MsaReproducibilityCalc := _fAv;    // 统一出口唯一裁定 / single final exit
bOk := TRUE;                             // 结果可用 / result usable
END_FUNCTION
