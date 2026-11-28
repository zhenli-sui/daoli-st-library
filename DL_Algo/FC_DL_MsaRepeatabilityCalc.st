(* ============ DL_Algo / FC_DL_MsaRepeatabilityCalc ============
   功能：MSA 均值-极差法设备变差 EV = Rbar * K1，量程闸 + 出口限幅
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：极差与变差 [mm]，K1 [无量纲]
   K1 口径：K1 按试验次数由入参给，本件不内置任何系数(零魔法数)；
        AIAG MSA-4 表中 2 次试验 0.8862、3 次试验 0.5908，由调用方配置
   手算回代：Rbar=0.5 mm，K1=0.8862 → EV = 0.5*0.8862 = 0.4431 mm
        量程 100 mm，0.4431 <= 100 → 不触量程闸
   红线：R19 非有限双判 + 出口写 0.0 安全值；R4 量程闸前置；R23 量纲回代
   错误码：0A01 非有限入参 / 0A02 组态域越界 / 0A03 变差越量程已限幅
   ============================================================ *)
FUNCTION FC_DL_MsaRepeatabilityCalc : REAL
VAR_INPUT
    fMeanRange : REAL := 0.0;      // 平均极差 Rbar [mm] / mean range of trials
    fK1        : REAL := 0.8862;   // 试验次数对应 K1 [无量纲] / K1 for trial count
    fRangeMax  : REAL := 100.0;    // 测量量程上限 [mm] / measurement span upper bound
END_VAR
VAR_OUTPUT
    bOk      : BOOL;    // TRUE=EV 可用 / TRUE when EV usable
    bBad     : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    bClamped : BOOL;    // TRUE=EV 触量程已限幅 / TRUE when EV clamped to span
    eErr     : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR
    _fEv : REAL;    // 设备变差 [mm] / equipment variation
END_VAR
FC_DL_MsaRepeatabilityCalc := 0.0;    // 返回值预置安全零 / preset safe zero
bOk := FALSE;        // 可用标志预置 / preset usable flag
bBad := FALSE;       // 故障标志预置 / preset fault flag
bClamped := FALSE;   // 限幅标志预置 / preset clamp flag
eErr := 16#0000_0000;    // 码字预置正常 / preset normal code
(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始入参 R19 *)
IF (fMeanRange <> fMeanRange) OR ((fMeanRange - fMeanRange) <> 0.0)
   OR (fK1 <> fK1) OR ((fK1 - fK1) <> 0.0)
   OR (fRangeMax <> fRangeMax) OR ((fRangeMax - fRangeMax) <> 0.0) THEN
    eErr := 16#0002_0A01;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 / keep safe zero
END_IF
(* 组态域闸：极差非负，K1 为正，量程为正 *)
IF (fMeanRange < 0.0) OR (fK1 <= 0.0) OR (fRangeMax <= 0.0) THEN
    eErr := 16#0002_0A02;    // 组态域越界码 / configuration domain code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 / keep safe zero
END_IF
_fEv := fMeanRange * fK1;    // EV = Rbar * K1 [mm] / equipment variation
IF (_fEv <> _fEv) OR ((_fEv - _fEv) <> 0.0) THEN
    eErr := 16#0002_0A01;    // 结果非有限码 / non-finite result code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0.0 / keep safe zero
END_IF
(* 量程闸：变差不可能大于量程，越限按量程限幅并报信息码 *)
IF _fEv > fRangeMax THEN
    _fEv := fRangeMax;       // 限幅到量程 / clamp to measurement span
    bClamped := TRUE;        // 置限幅标志 / set clamp flag
    eErr := 16#0002_0A03;    // 变差越量程信息码 / EV over span info code
END_IF
FC_DL_MsaRepeatabilityCalc := _fEv;    // 统一出口唯一裁定 / single final exit
bOk := TRUE;                           // 结果可用 / result usable
END_FUNCTION
