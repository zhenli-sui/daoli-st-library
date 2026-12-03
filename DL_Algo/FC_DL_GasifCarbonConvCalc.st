(*
  Component : FC_DL_GasifCarbonConvCalc
  Category  : DL_Algo ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 由渣样含碳、飞灰含碳与产气量反算碳转化率 [%] 及未转化损失。
              碳输入 = 干煤量 × 煤含碳率；碳输出（未转化）= 渣量 × 渣含碳 + 灰量 × 灰含碳 + 产气带出碳；
              转化率 = (输入 - 未转化) / 输入 × 100。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 各量为 kg/h；含碳率 % → 比值 ×0.01；产气带出碳 = 产气量 × (CO+CO2+CH4 碳数当量) × 12/22.414 / 1000
              （本件简化为「产气碳当量比 fGasCarbonKgNm3」引脚，默认 0.020 kg C/Nm3）。
  典型算例  : fDryCoalKgH=43896、fCoalCPct=72、fSlagKgH=3500、fSlagCPct=8、
              fAshKgH=1200、fAshCPct=25、fGasNm3h=68000、fGasCarbonKgNm3=0.020
              → 碳输入 = 43896×0.72 = 31605.1 kg/h
              → 渣碳 = 280.0、灰碳 = 300.0、产气碳 = 1360.0 → 未转化 = 1940.0 kg/h
              → 转化率 = (31605.1−1940.0)/31605.1×100 = 93.86 %
  边界安全  : 干煤量与含碳率正域闸（碳输入分母）；各项非负域；产气碳当量非负；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；转化率夹 [0,100] 并置越域标志（信息级）。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GasifCarbonConvCalc : BOOL
VAR_INPUT
    fDryCoalKgH      : LREAL := 43896.0;  // 干煤流量 [kg/h] / Dry coal flow
    fCoalCPct        : LREAL := 72.0;     // 煤含碳率 [%] / Coal carbon content
    fSlagKgH         : LREAL := 3500.0;   // 渣排出量 [kg/h] / Slag discharge
    fSlagCPct        : LREAL := 8.0;      // 渣含碳率 [%] / Slag carbon content
    fAshKgH          : LREAL := 1200.0;   // 飞灰量 [kg/h] / Fly ash flow
    fAshCPct         : LREAL := 25.0;     // 飞灰含碳率 [%] / Fly ash carbon content
    fGasNm3h         : LREAL := 68000.0;  // 粗合成气产量 [Nm3/h] / Raw syngas flow
    fGasCarbonKgNm3  : LREAL := 0.020;    // 产气碳当量 [kg C/Nm3] / Carbon equivalent in gas
    fEps             : LREAL := 1.0E-6;   // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fCarbonInKgH  : LREAL;                // 碳输入 [kg/h] / Carbon input
    fCarbonLossKgH: LREAL;                // 未转化碳 [kg/h] / Unconverted carbon
    fConvPct      : LREAL;                // 碳转化率 [%] / Carbon conversion
    bClamped      : BOOL;                 // 转化率越域被夹（信息级）[-] / Conversion clamped
    bValid        : BOOL;                 // 结果有效回执 [-] / Result validity receipt
    bBadInput     : BOOL;                 // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId        : UINT;                 // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;   // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;   // 入参域闸 [-] / Domain gate
    _fIn     : LREAL;  // 碳输入中间量 [kg/h] / Intermediate carbon input
    _fSlagC  : LREAL;  // 渣碳 [kg/h] / Slag carbon
    _fAshC   : LREAL;  // 灰碳 [kg/h] / Ash carbon
    _fGasC   : LREAL;  // 产气碳 [kg/h] / Gas carbon
    _fLoss   : LREAL;  // 未转化中间量 [kg/h] / Intermediate loss
    _fConv   : LREAL;  // 转化率中间量 [%] / Intermediate conversion
    _bClamp  : BOOL;   // 夹取标志 [-] / Clamp flag
    _bOutFin : BOOL;   // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GCC_PCT2R : LREAL := 0.01;   // 百分比到比值 [-] / Percent to ratio
    DL_GCC_MAX   : LREAL := 100.0;  // 转化率上限 [%] / Conversion ceiling
END_VAR

(* 段 1 · 入参非有限闸（全部 9 个浮点入参） *)
_bFin := (fDryCoalKgH = fDryCoalKgH) AND (fCoalCPct = fCoalCPct) AND (fSlagKgH = fSlagKgH)
         AND (fSlagCPct = fSlagCPct) AND (fAshKgH = fAshKgH) AND (fAshCPct = fAshCPct)
         AND (fGasNm3h = fGasNm3h) AND (fGasCarbonKgNm3 = fGasCarbonKgNm3) AND (fEps = fEps);
(* 段 2 · 域闸 *)
_bDom := (fDryCoalKgH > fEps) AND (fCoalCPct > fEps) AND (fCoalCPct <= 100.0)
         AND (fSlagKgH >= 0.0) AND (fSlagCPct >= 0.0) AND (fSlagCPct <= 100.0)
         AND (fAshKgH >= 0.0) AND (fAshCPct >= 0.0) AND (fAshCPct <= 100.0)
         AND (fGasNm3h >= 0.0) AND (fGasCarbonKgNm3 >= 0.0);

(* 段 3 · 主算式 *)
_fIn := 0.0;  _fSlagC := 0.0;  _fAshC := 0.0;  _fGasC := 0.0;  _fLoss := 0.0;  _fConv := 0.0;
_bClamp := FALSE;
IF _bFin AND _bDom THEN
    _fIn    := fDryCoalKgH * fCoalCPct * DL_GCC_PCT2R;          // 碳输入 [kg/h]
    _fSlagC := fSlagKgH * fSlagCPct * DL_GCC_PCT2R;             // 渣碳
    _fAshC  := fAshKgH * fAshCPct * DL_GCC_PCT2R;               // 灰碳
    _fGasC  := fGasNm3h * fGasCarbonKgNm3;                      // 产气碳
    _fLoss  := _fSlagC + _fAshC + _fGasC;                       // 未转化合计
    IF _fIn > fEps THEN
        _fConv := (_fIn - _fLoss) * DL_GCC_MAX / _fIn;          // 转化率 [%]，分母已闸
    ELSE
        _fConv := 0.0;
    END_IF
    (* 可表域夹取：判据取夹前原始值，越域即置信息级标志 *)
    IF _fConv < 0.0 THEN
        _fConv := 0.0;
        _bClamp := TRUE;
    ELSIF _fConv > DL_GCC_MAX THEN
        _fConv := DL_GCC_MAX;
        _bClamp := TRUE;
    END_IF
END_IF

(* 段 4 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fIn <> _fIn) OR (_fLoss <> _fLoss) OR (_fConv <> _fConv)))
            AND (NOT (((_fIn - _fIn) <> (_fIn - _fIn))
                  OR ((_fLoss - _fLoss) <> (_fLoss - _fLoss))
                  OR ((_fConv - _fConv) <> (_fConv - _fConv))));

(* 段 5 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fCarbonInKgH   := _fIn;
    fCarbonLossKgH := _fLoss;
    fConvPct       := _fConv;
    bClamped       := _bClamp;
    bValid         := TRUE;
ELSE
    fCarbonInKgH   := 0.0;
    fCarbonLossKgH := 0.0;
    fConvPct       := 0.0;
    bClamped       := FALSE;
    bValid         := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GasifCarbonConvCalc := bValid;
END_FUNCTION
