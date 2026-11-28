(* ============ DL_Device / FC_DL_SsiBitLenValidChk ============
   功能：数据位 + 状态位总长合法性(>0 且 <=32)，越域给纠偏后总位数
   版本：v1.0.0  日期：2026-11-29  轮次：R96  依赖：仅 IEC 61131-3 标准
   单位：位 [位]
   纠偏口径：纠偏是"给调用方的可继续配置值"，不是对实测帧的修改；
        数据位下限 1(无数据位无意义)，总长上限 32(DWORD 容器)；
        纠偏方向单一(只夹不改号)，并同时置 bCorrected 供上层留痕
   手算回代：数据 24 + 状态 3 = 27 → 合法，返回 27，bCorrected=FALSE
        数据 30 + 状态 4 = 34 → 越上限，返回 32，bCorrected=TRUE
        数据 0 + 状态 2 = 2 → 数据位下限纠偏，数据位 1、返回 3，bCorrected=TRUE
   红线：无浮点、无除零；纠偏值与判据同源(同一 nDataC/nStatC)
   错误码：0B01 数据位为 0 已纠偏 / 0B02 总长越上限已纠偏 / 0B03 状态位越域
   ============================================================ *)
FUNCTION FC_DL_SsiBitLenValidChk : UINT
VAR_INPUT
    uDataBits   : UINT := 24;    // 数据位宽 [位] / data bit count
    uStatusBits : UINT := 3;     // 状态位宽 [位] / status bit count
END_VAR
VAR_OUTPUT
    bValid     : BOOL;    // TRUE=原始入参即合法 / TRUE when inputs already legal
    bCorrected : BOOL;    // TRUE=已给出纠偏值 / TRUE when a corrected value is issued
    nTotalBits : DINT;     // 纠偏后总位数 [位] / corrected total bit count
    bOk        : BOOL;    // TRUE=出口值可用 / TRUE when the output is usable
    bBad       : BOOL;    // TRUE=本拍报错 / TRUE when rejected this scan
    eErr       : UDINT;   // 信息/故障码，0=正常 / status code, zero normal
END_VAR
VAR CONSTANT
    N_DATA_MIN : DINT := 1;     // 数据位下限 [位] / minimum data bits
    N_STAT_MAX : DINT := 16;    // 状态位上限 [位] / maximum status bits
    N_TOT_MAX  : DINT := 32;    // 总长上限 [位] / maximum total bits
END_VAR
VAR
    nDataC : DINT;    // 纠偏后数据位 [位] / corrected data bits
    nStatC : DINT;    // 纠偏后状态位 [位] / corrected status bits
    nTotC  : DINT;    // 纠偏后总位数 [位] / corrected total bits
END_VAR
FC_DL_SsiBitLenValidChk := 0;    // 返回值预置 0 / preset zero
bValid := FALSE;       // 合法标志预置 / preset valid flag
bCorrected := FALSE;   // 纠偏标志预置 / preset corrected flag
nTotalBits := 0;       // 总位数出口预置 / preset total bits
bOk := FALSE;          // 可用标志预置 / preset usable flag
bBad := FALSE;         // 报错标志预置 / preset reject flag
eErr := 16#0000_0000;  // 码字预置正常 / preset normal code
nDataC := UINT_TO_DINT(uDataBits);    // 数据位入纠偏量 / load data bits
nStatC := UINT_TO_DINT(uStatusBits);  // 状态位入纠偏量 / load status bits
(* 数据位下限纠偏：0 数据位无法承载位置值 *)
IF nDataC < N_DATA_MIN THEN
    nDataC := N_DATA_MIN;    // 抬到下限 / raise to the minimum
    bCorrected := TRUE;      // 置纠偏标志 / set corrected flag
    eErr := 16#0003_0B01;    // 数据位为 0 纠偏码 / zero data bits corrected
END_IF
(* 状态位上限纠偏：状态位超过 16 位不符合任何公开 SSI 帧格式 *)
IF nStatC > N_STAT_MAX THEN
    nStatC := N_STAT_MAX;    // 压到状态位上限 / clamp to the status maximum
    bCorrected := TRUE;      // 置纠偏标志 / set corrected flag
    eErr := 16#0003_0B03;    // 状态位越域纠偏码 / status bits corrected
END_IF
nTotC := nDataC + nStatC;    // 总位数 / total bits
(* 总长上限纠偏：先扣状态位再扣数据位，保证纠偏后仍 1 位数据起 *)
IF nTotC > N_TOT_MAX THEN
    nStatC := N_TOT_MAX - nDataC;    // 优先压状态位 / shrink status first
    IF nStatC < 0 THEN
        nStatC := 0;                 // 状态位不可为负 / status cannot be negative
        nDataC := N_TOT_MAX;         // 数据位独占上限 / data takes the whole budget
    END_IF
    nTotC := nDataC + nStatC;        // 重算总位数 / recompute the total
    bCorrected := TRUE;              // 置纠偏标志 / set corrected flag
    eErr := 16#0003_0B02;            // 总长越上限纠偏码 / total bits corrected
END_IF
nTotalBits := nTotC;                 // 总位数出口 / total bits output
bValid := NOT bCorrected;            // 未纠偏即原始合法 / legal when nothing corrected
bOk := TRUE;                         // 出口值可用 / output usable
FC_DL_SsiBitLenValidChk := DINT_TO_UINT(nTotC);    // 统一出口返回总位数 / single exit
END_FUNCTION
