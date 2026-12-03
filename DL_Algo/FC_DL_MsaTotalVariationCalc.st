(* ============ DL_Algo / FC_DL_MsaTotalVariationCalc ============
   功能：总变差 TV = SQRT(GRR^2 + PV^2)，非有限与负输入闸 + 出口写安全值
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：变差 [mm]
   手算回代：GRR=0.4463 mm，PV=0.3220 mm
        TV = SQRT(0.19918 + 0.10368) = SQRT(0.30286) = 0.5503 mm
        0.5503 >= 0.4463 且 >= 0.3220，合成为两分量的上界，量级自洽
   红线：R19 非有限双判 + 判据与出口同源；负输入为组态故障不是限幅对象
   错误码：0E01 非有限入参 / 0E02 变差为负 / 0E03 合成结果非有限
   ============================================================ *)
FUNCTION FC_DL_MsaTotalVariationCalc : REAL
VAR_INPUT
    fGrr : REAL := 0.0;    // 合成量具变差 GRR [mm] / combined gauge variation
    fPv  : REAL := 0.0;    // 零件间变差 PV [mm] / part variation
END_VAR
VAR_OUTPUT
    bOk  : BOOL;    // TRUE=TV 可用 / TRUE when TV usable
    bBad : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR
    _fTv : REAL;    // 总变差 [mm] / total variation
END_VAR
FC_DL_MsaTotalVariationCalc := 0.0;    // 返回值预置安全零 / preset safe zero
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 故障标志预置 / preset fault flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始入参 R19 *)
IF (fGrr <> fGrr) OR ((fGrr - fGrr) <> 0.0)
   OR (fPv <> fPv) OR ((fPv - fPv) <> 0.0) THEN
    eErr := 16#0002_0E01;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
(* 负输入闸：方差为负属组态错误，不做限幅掩盖 *)
IF (fGrr < 0.0) OR (fPv < 0.0) THEN
    eErr := 16#0002_0E02;    // 变差为负码 / negative variation code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
_fTv := SQRT(fGrr * fGrr + fPv * fPv);    // 合成总变差 [mm] / total variation
IF (_fTv <> _fTv) OR ((_fTv - _fTv) <> 0.0) THEN
    eErr := 16#0002_0E03;    // 合成结果非有限码 / non-finite result code
    bBad := TRUE;            // 置故障标志 / set fault flag
    FC_DL_MsaTotalVariationCalc := 0.0;    // 出口写安全值 / write safe value
    RETURN;
END_IF
FC_DL_MsaTotalVariationCalc := _fTv;    // 统一出口唯一裁定 / single final exit
bOk := TRUE;                            // 结果可用 / result usable
END_FUNCTION
