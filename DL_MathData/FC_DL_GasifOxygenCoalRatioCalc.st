(*
  Component : FC_DL_GasifOxygenCoalRatioCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 氧煤比与理论氧量计算：按煤质热值、氧纯度与负荷折算氧量 [Nm3/h]。
              理论氧量 = 干煤量 × 单位氧耗（由煤热值与氧纯度修正）；氧煤比 = 氧量 / 干煤量。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 煤热值 MJ/kg；基准单位氧耗 0.85 Nm3 O2/kg 煤（对 25 MJ/kg 基准），
              按热值线性修正：q = 0.85 × (LHV / 25)；氧纯度修正：/(纯度/99.5)；
              1 kmol O2 = 22.414 Nm3（隐含在基准系数内）。
  典型算例  : fDryCoalKgH=43896、fLhvMjKg=25.0、fO2PurityPct=99.5、fLoadPct=100
              → q = 0.85×1.0 = 0.85 Nm3/kg；氧量 = 43896×0.85×1.0 = 37311.6 Nm3/h
              → 氧煤比 = 37311.6/43896 = 0.850 Nm3/kg
  边界安全  : 干煤量 / 热值 / 氧纯度三处正域闸（防除零）；负荷 (0,120] %；纯度 [90,100] %；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；域外实值出口改写 0.0。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GasifOxygenCoalRatioCalc : BOOL
VAR_INPUT
    fDryCoalKgH   : LREAL := 43896.0;  // 干煤流量 [kg/h] / Dry coal flow
    fLhvMjKg      : LREAL := 25.0;     // 煤低位热值 [MJ/kg] / Coal lower heating value
    fO2PurityPct  : LREAL := 99.5;     // 氧气纯度 [%] / Oxygen purity
    fLoadPct      : LREAL := 100.0;    // 负荷率 [%] / Load ratio
    fEps          : LREAL := 1.0E-6;   // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fUnitO2Nm3Kg  : LREAL;             // 单位氧耗 [Nm3/kg] / Specific oxygen demand
    fO2FlowNm3h   : LREAL;             // 理论氧量 [Nm3/h] / Theoretical oxygen flow
    fO2CoalRatio  : LREAL;             // 氧煤比 [Nm3/kg] / Oxygen to coal ratio
    fCoalLoadKgH  : LREAL;             // 负荷修正后煤量 [kg/h] / Load-corrected coal flow
    bValid        : BOOL;              // 结果有效回执 [-] / Result validity receipt
    bBadInput     : BOOL;              // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId        : UINT;              // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin     : BOOL;   // 入参有限性闸 [-] / Finiteness gate
    _bDom     : BOOL;   // 入参域闸 [-] / Domain gate
    _fQ       : LREAL;  // 单位氧耗中间量 [Nm3/kg] / Intermediate specific oxygen
    _fCoal    : LREAL;  // 负荷修正煤量 [kg/h] / Load-corrected coal
    _fO2      : LREAL;  // 氧量中间量 [Nm3/h] / Intermediate oxygen flow
    _fRatio   : LREAL;  // 氧煤比中间量 [Nm3/kg] / Intermediate ratio
    _fPurDen  : LREAL;  // 纯度修正分母 [-] / Purity denominator
    _bOutFin  : BOOL;   // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GOC_LHV_REF : LREAL := 25.0;    // 热值基准 [MJ/kg] / Reference heating value
    DL_GOC_Q_REF   : LREAL := 0.85;    // 基准单位氧耗 [Nm3 O2/kg] / Reference specific oxygen
    DL_GOC_PUR_REF : LREAL := 99.5;    // 纯度基准 [%] / Reference purity
    DL_GOC_PCT2R   : LREAL := 0.01;    // 百分比到比值 [-] / Percent to ratio
END_VAR

(* 段 1 · 入参非有限闸（全部 5 个浮点入参） *)
_bFin := (fDryCoalKgH = fDryCoalKgH) AND (fLhvMjKg = fLhvMjKg) AND (fO2PurityPct = fO2PurityPct)
         AND (fLoadPct = fLoadPct) AND (fEps = fEps);
(* 段 2 · 域闸 *)
_bDom := (fDryCoalKgH > fEps) AND (fLhvMjKg > fEps) AND (fLhvMjKg <= 40.0)
         AND (fO2PurityPct >= 90.0) AND (fO2PurityPct <= 100.0)
         AND (fLoadPct > fEps) AND (fLoadPct <= 120.0);

(* 段 3 · 主算式（纯度分母先合成单体再判零） *)
_fQ := 0.0;  _fCoal := 0.0;  _fO2 := 0.0;  _fRatio := 0.0;  _fPurDen := 0.0;
IF _bFin AND _bDom THEN
    _fPurDen := fO2PurityPct * DL_GOC_PCT2R / (DL_GOC_PUR_REF * DL_GOC_PCT2R);   // 纯度归一因子
    IF _fPurDen > fEps THEN
        _fQ := DL_GOC_Q_REF * (fLhvMjKg / DL_GOC_LHV_REF) / _fPurDen;             // 单位氧耗 [Nm3/kg]
    ELSE
        _fQ := 0.0;
    END_IF
    _fCoal  := fDryCoalKgH * fLoadPct * DL_GOC_PCT2R;                             // 负荷修正煤量 [kg/h]
    _fO2    := _fCoal * _fQ;                                                     // 氧量 [Nm3/h]
    _fRatio := _fO2 / fDryCoalKgH;                                               // 氧煤比，分母已闸
END_IF

(* 段 4 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fQ <> _fQ) OR (_fCoal <> _fCoal) OR (_fO2 <> _fO2) OR (_fRatio <> _fRatio)))
            AND (NOT (((_fQ - _fQ) <> (_fQ - _fQ))
                  OR ((_fCoal - _fCoal) <> (_fCoal - _fCoal))
                  OR ((_fO2 - _fO2) <> (_fO2 - _fO2))
                  OR ((_fRatio - _fRatio) <> (_fRatio - _fRatio))));

(* 段 5 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fUnitO2Nm3Kg := _fQ;
    fO2FlowNm3h  := _fO2;
    fO2CoalRatio := _fRatio;
    fCoalLoadKgH := _fCoal;
    bValid       := TRUE;
ELSE
    fUnitO2Nm3Kg := 0.0;
    fO2FlowNm3h  := 0.0;
    fO2CoalRatio := 0.0;
    fCoalLoadKgH := 0.0;
    bValid       := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GasifOxygenCoalRatioCalc := bValid;
END_FUNCTION
