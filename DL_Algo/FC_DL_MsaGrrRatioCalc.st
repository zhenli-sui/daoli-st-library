(* ============ DL_Algo / FC_DL_MsaGrrRatioCalc ============
   功能：合成 GRR = SQRT(EV^2 + AV^2) 并输出 %GRR 与 %PV(均以总变差 TV 为基准)
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：EV/AV/PV/TV 与 GRR [mm]，占比 [%]
   百分比口径：%GRR = 100*GRR/TV，%PV = 100*PV/TV；TV<=0 时两项占比无定义，
        置组态故障码并按 0 出口，绝不输出 Inf
   手算回代：EV=0.4431，AV=0.0530 → GRR = SQRT(0.19634+0.00281) = 0.4463 mm
        PV=0.3220，TV=0.5503 → %GRR = 81.1%，%PV = 58.5%(同一 TV 基准)
   红线：R19 非有限双判 + 出口同源写安全值；R4 除零由 TV>0 闸前置
   错误码：0C01 非有限入参 / 0C02 组态域越界 / 0C03 合并变差非有限
   ============================================================ *)
FUNCTION FC_DL_MsaGrrRatioCalc : REAL
VAR_INPUT
    fEv : REAL := 0.0;    // 设备变差 EV [mm] / equipment variation
    fAv : REAL := 0.0;    // 再现性 AV [mm] / appraiser variation
    fPv : REAL := 0.0;    // 零件间变差 PV [mm] / part variation
    fTv : REAL := 0.0;    // 总变差 TV [mm] / total variation
END_VAR
VAR_OUTPUT
    fPctGrr : REAL;    // GRR 占 TV 百分比 [%] / GRR ratio in percent
    fPctPv  : REAL;    // PV 占 TV 百分比 [%] / PV ratio in percent
    bOk     : BOOL;    // TRUE=三项结果可用 / TRUE when all results usable
    bBad    : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr    : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR
    _fGrr : REAL;    // 合成变差 [mm] / combined GRR
END_VAR
FC_DL_MsaGrrRatioCalc := 0.0;    // 返回值预置安全零 / preset safe zero
fPctGrr := 0.0;                  // 占比出口安全值 / safe ratio
fPctPv := 0.0;                   // 占比出口安全值 / safe ratio
bOk := FALSE;                    // 可用标志预置 / preset usable flag
bBad := FALSE;                   // 故障标志预置 / preset fault flag
eErr := 16#0000_0000;            // 码字预置正常 / preset normal code
(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始入参 R19 *)
IF (fEv <> fEv) OR ((fEv - fEv) <> 0.0)
   OR (fAv <> fAv) OR ((fAv - fAv) <> 0.0)
   OR (fPv <> fPv) OR ((fPv - fPv) <> 0.0)
   OR (fTv <> fTv) OR ((fTv - fTv) <> 0.0) THEN
    eErr := 16#0002_0C01;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
(* 组态域闸：三项变差非负，TV 为正才有百分比基准 *)
IF (fEv < 0.0) OR (fAv < 0.0) OR (fPv < 0.0) OR (fTv <= 0.0) THEN
    eErr := 16#0002_0C02;    // 组态域越界码 / configuration domain code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
_fGrr := SQRT(fEv * fEv + fAv * fAv);    // 合成 GRR [mm] / combined GRR
IF (_fGrr <> _fGrr) OR ((_fGrr - _fGrr) <> 0.0) THEN
    eErr := 16#0002_0C03;    // 合成结果非有限码 / non-finite combined result
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 安全值 / keep safe zero
END_IF
fPctGrr := 100.0 * _fGrr / fTv;    // %GRR [%] / GRR ratio, TV gated positive
fPctPv := 100.0 * fPv / fTv;       // %PV [%] / PV ratio on the same basis
IF (fPctGrr <> fPctGrr) OR ((fPctGrr - fPctGrr) <> 0.0)
   OR (fPctPv <> fPctPv) OR ((fPctPv - fPctPv) <> 0.0) THEN
    fPctGrr := 0.0;          // 占比非有限回安全值 / fall back to zero
    fPctPv := 0.0;           // 占比非有限回安全值 / fall back to zero
    eErr := 16#0002_0C03;    // 占比非有限码 / non-finite ratio code
    bBad := TRUE;            // 置故障标志 / set fault flag
    FC_DL_MsaGrrRatioCalc := 0.0;    // 返回安全零 / return safe zero
    RETURN;
END_IF
FC_DL_MsaGrrRatioCalc := _fGrr;    // 统一出口唯一裁定 / single final exit
bOk := TRUE;                       // 结果可用 / results usable
END_FUNCTION
