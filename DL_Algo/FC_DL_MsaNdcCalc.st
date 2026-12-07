(* ============ DL_Algo / FC_DL_MsaNdcCalc ============
   功能：可区分类别数 ndc = 1.41*PV/GRR，向下取整；GRR=0 闸
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：PV/GRR [mm]，ndc [类]
   取整口径：被取整量恒非负时 TRUNC 即向下取整，故直接 REAL_TO_INT(TRUNC(v))；
        严禁写 TRUNC(v)+1(整除点会多算一类，历史事故 R153)
   手算回代：PV=0.3220，GRR=0.4463 → 1.41*0.3220/0.4463 = 1.0173 → ndc = 1
        整除点用例：PV=0.4463 且 GRR=0.4463 → 1.41 → ndc = 1(不加一)
   红线：R19 非有限双判；R4 除零由 GRR>0 闸前置；R10 标准转换函数
   错误码：1001 非有限入参 / 1002 组态域越界自 GRR / 1003 ndc 上界饱和
   ============================================================ *)
FUNCTION FC_DL_MsaNdcCalc : INT
VAR_INPUT
    fPv     : REAL := 0.0;      // 零件间变差 PV [mm] / part variation
    fGrr    : REAL := 1.0;      // 合成量具变差 GRR [mm] / combined gauge variation
    fNdcMax : REAL := 100.0;    // ndc 可表上限 [类] / representable upper bound
END_VAR
VAR_OUTPUT
    fNdcRaw : REAL;    // 未取整 ndc [类] / unrounded category count
    bSat    : BOOL;    // TRUE=ndc 触上界饱和 / TRUE when ndc saturated
    bOk     : BOOL;    // TRUE=ndc 可用 / TRUE when ndc usable
    bBad    : BOOL;    // TRUE=本拍故障 / TRUE when fault this scan
    eErr    : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR
    _fV : REAL;    // 未取整量 [类] / unrounded value
END_VAR
FC_DL_MsaNdcCalc := 0;    // 返回值预置安全零 / preset safe zero
fNdcRaw := 0.0;           // 原始量出口安全值 / safe raw value
bSat := FALSE;            // 饱和标志预置 / preset saturation FALSE
bOk := FALSE;             // 可用标志预置 / preset usable flag
bBad := FALSE;            // 故障标志预置 / preset fault flag
eErr := 16#0000_0000;     // 码字预置正常 / preset normal code
(* 非有限闸：NaN 自反 + Inf 差值双判，判据取原始入参 R19 *)
IF (fPv <> fPv) OR ((fPv - fPv) <> 0.0)
   OR (fGrr <> fGrr) OR ((fGrr - fGrr) <> 0.0)
   OR (fNdcMax <> fNdcMax) OR ((fNdcMax - fNdcMax) <> 0.0) THEN
    eErr := 16#0002_1001;    // 非有限入参码 / non-finite input code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0 / keep safe zero
END_IF
(* 组态域闸：GRR 必须为正防除零，PV 非负，上界为正 *)
IF (fGrr <= 0.0) OR (fPv < 0.0) OR (fNdcMax <= 0.0) THEN
    eErr := 16#0002_1002;    // 组态域越界码 / configuration domain code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0 / keep safe zero
END_IF
_fV := 1.41 * fPv / fGrr;    // ndc 未取整量 [类] / unrounded ndc
IF (_fV <> _fV) OR ((_fV - _fV) <> 0.0) THEN
    eErr := 16#0002_1001;    // 结果非有限码 / non-finite result code
    bBad := TRUE;            // 置故障标志 / set fault flag
    RETURN;                  // 出口保持 0 / keep safe zero
END_IF
fNdcRaw := _fV;              // 未取整量出口 / raw value output
IF _fV > fNdcMax THEN
    _fV := fNdcMax;          // 上界饱和 / saturate to upper bound
    bSat := TRUE;            // 置饱和标志 / set saturation flag
    eErr := 16#0002_1003;    // ndc 上界饱和信息码 / saturation info code
END_IF
(* 恒非负量直接 TRUNC 即向下取整，禁止 +1 R153 *)
FC_DL_MsaNdcCalc := REAL_TO_INT(TRUNC(_fV));    // 向下取整出口 / floored integer exit
bOk := TRUE;                                    // 结果可用 / result usable
END_FUNCTION
