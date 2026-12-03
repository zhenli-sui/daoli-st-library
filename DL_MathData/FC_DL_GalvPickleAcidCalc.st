(*
  Component : FC_DL_GalvPickleAcidCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 酸洗槽游离酸与亚铁离子物料平衡：按过钢量与酸耗折算补酸量 / 排酸量 [L/h]。
              酸耗率 = 过钢量 × 吨钢酸耗；补酸量 = 酸耗率 / (浓度 × 密度)；排酸量按亚铁产生率 / 允许浓度余量。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 酸耗 g/kg → kg/h 除以 1000；浓度 % → 比值 ×0.01；盐酸密度 1.15 kg/L；
              亚铁 g/L 为体积浓度（mg/L 与 g/L 差 1000×：1 g/L = 1000 mg/L）。
  典型算例  : fStripKgH=50000、fAcidGPerKg=8、fAcidConcPct=31、fFeDissGPerKg=2.5、
              fFeCurGPerL=60、fFeMaxGPerL=90
              → 酸耗 = 50000×8/1000 = 400 kg/h；补酸 = 400/(0.31×1.15) = 1122.0 L/h
              → 亚铁产生 = 50000×2.5/1000 = 125 kg/h；余量 30 g/L → 排酸 = 125000/30 = 4166.7 L/h
  边界安全  : 浓度 / 密度 / 余量浓度三处正域闸防除零；余量 ≤ 0 时排酸量置 0 并给信息级标志；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；域外实值出口改写 0.0。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GalvPickleAcidCalc : BOOL
VAR_INPUT
    fStripKgH      : LREAL := 50000.0;  // 过钢量（处理量）[kg/h] / Strip throughput
    fAcidGPerKg    : LREAL := 8.0;      // 吨钢酸耗 [g/kg] / Acid consumption per kg steel
    fAcidConcPct   : LREAL := 31.0;     // 补加酸质量浓度 [%] / Make-up acid concentration
    fAcidDensKgL   : LREAL := 1.15;     // 补加酸密度 [kg/L] / Make-up acid density
    fFeDissGPerKg  : LREAL := 2.5;      // 吨钢溶铁量 [g/kg] / Iron dissolution per kg steel
    fFeCurGPerL    : LREAL := 60.0;     // 当前亚铁浓度 [g/L] / Current ferrous concentration
    fFeMaxGPerL    : LREAL := 90.0;     // 允许亚铁上限 [g/L] / Allowed ferrous limit
    fEps           : LREAL := 1.0E-6;   // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fAcidUseKgH  : LREAL;              // 酸耗率 [kg/h] / Acid consumption rate
    fAcidMakeupLh: LREAL;              // 补酸量 [L/h] / Make-up acid flow
    fFeGenKgH    : LREAL;              // 亚铁产生率 [kg/h] / Ferrous generation rate
    fBleedLh     : LREAL;              // 排酸量 [L/h] / Bleed flow
    bBleedReq    : BOOL;               // 需排酸标志（余量不足）[-] / Bleed required
    bValid       : BOOL;               // 结果有效回执 [-] / Result validity receipt
    bBadInput    : BOOL;               // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId       : UINT;               // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;    // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;    // 入参域闸 [-] / Domain gate
    _fUse    : LREAL;   // 酸耗中间量 [kg/h] / Intermediate acid consumption
    _fMakeup : LREAL;   // 补酸中间量 [L/h] / Intermediate make-up flow
    _fFeGen  : LREAL;   // 亚铁产生中间量 [kg/h] / Intermediate ferrous generation
    _fBleed  : LREAL;   // 排酸中间量 [L/h] / Intermediate bleed flow
    _fHead   : LREAL;   // 亚铁浓度余量 [g/L] / Ferrous headroom
    _bBleed  : BOOL;    // 排酸需求中间标志 [-] / Intermediate bleed flag
    _bOutFin : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GPA_G2KG : LREAL := 0.001;   // 克到千克系数 [kg/g] / Grams to kilograms
    DL_GPA_PCT2R: LREAL := 0.01;    // 百分比到比值 [-] / Percent to ratio
END_VAR

(* 段 1 · 入参非有限闸（全部 8 个浮点入参） *)
_bFin := (NOT ((fStripKgH <> fStripKgH) OR (fAcidGPerKg <> fAcidGPerKg) OR (fAcidConcPct <> fAcidConcPct)
          OR (fAcidDensKgL <> fAcidDensKgL) OR (fFeDissGPerKg <> fFeDissGPerKg)
          OR (fFeCurGPerL <> fFeCurGPerL) OR (fFeMaxGPerL <> fFeMaxGPerL) OR (fEps <> fEps)))
        AND (NOT (((fStripKgH - fStripKgH) <> (fStripKgH - fStripKgH))
              OR ((fAcidGPerKg - fAcidGPerKg) <> (fAcidGPerKg - fAcidGPerKg))
              OR ((fAcidConcPct - fAcidConcPct) <> (fAcidConcPct - fAcidConcPct))
              OR ((fAcidDensKgL - fAcidDensKgL) <> (fAcidDensKgL - fAcidDensKgL))
              OR ((fFeDissGPerKg - fFeDissGPerKg) <> (fFeDissGPerKg - fFeDissGPerKg))
              OR ((fFeCurGPerL - fFeCurGPerL) <> (fFeCurGPerL - fFeCurGPerL))
              OR ((fFeMaxGPerL - fFeMaxGPerL) <> (fFeMaxGPerL - fFeMaxGPerL))
              OR ((fEps - fEps) <> (fEps - fEps))));
_bDom := (fStripKgH >= 0.0) AND (fAcidGPerKg >= 0.0) AND (fFeDissGPerKg >= 0.0)
         AND (fAcidConcPct > fEps) AND (fAcidDensKgL > fEps)   // 两处分母正域（防除零）
         AND (fFeCurGPerL >= 0.0) AND (fFeMaxGPerL > fEps);

(* 段 2 · 主算式 *)
_fUse := 0.0;  _fMakeup := 0.0;  _fFeGen := 0.0;  _fBleed := 0.0;  _fHead := 0.0;  _bBleed := FALSE;
IF _bFin AND _bDom THEN
    _fUse    := fStripKgH * fAcidGPerKg * DL_GPA_G2KG;                          // 酸耗 [kg/h]
    _fMakeup := _fUse / (fAcidConcPct * DL_GPA_PCT2R * fAcidDensKgL);           // 补酸 [L/h]，分母已闸
    _fFeGen  := fStripKgH * fFeDissGPerKg * DL_GPA_G2KG;                        // 亚铁产生 [kg/h]
    _fHead   := fFeMaxGPerL - fFeCurGPerL;                                     // 浓度余量 [g/L]
    IF _fHead > fEps THEN
        _fBleed := _fFeGen * 1000.0 / _fHead;    // kg/h ÷ g/L = L/h（1 kg = 1000 g）
        _bBleed := _fBleed > fEps;
    ELSE
        _fBleed := 0.0;                           // 余量耗尽 → 排酸量给 0，由 bBleedReq 报出
        _bBleed := TRUE;
    END_IF
END_IF

(* 段 3 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fUse <> _fUse) OR (_fMakeup <> _fMakeup) OR (_fFeGen <> _fFeGen)
             OR (_fBleed <> _fBleed) OR (_fHead <> _fHead)))
            AND (NOT (((_fUse - _fUse) <> (_fUse - _fUse))
                  OR ((_fMakeup - _fMakeup) <> (_fMakeup - _fMakeup))
                  OR ((_fFeGen - _fFeGen) <> (_fFeGen - _fFeGen))
                  OR ((_fBleed - _fBleed) <> (_fBleed - _fBleed))
                  OR ((_fHead - _fHead) <> (_fHead - _fHead))));

(* 段 4 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fAcidUseKgH   := _fUse;
    fAcidMakeupLh := _fMakeup;
    fFeGenKgH     := _fFeGen;
    fBleedLh      := _fBleed;
    bBleedReq     := _bBleed;
    bValid        := TRUE;
ELSE
    fAcidUseKgH   := 0.0;
    fAcidMakeupLh := 0.0;
    fFeGenKgH     := 0.0;
    fBleedLh      := 0.0;
    bBleedReq     := FALSE;
    bValid        := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GalvPickleAcidCalc := bValid;
END_FUNCTION
