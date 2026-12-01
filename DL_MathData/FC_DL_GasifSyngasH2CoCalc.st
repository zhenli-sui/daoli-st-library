(*
  Component : FC_DL_GasifSyngasH2CoCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 合成气组分归一与 H2/CO 比计算：8 组分数组输入（CO/H2/CO2/CH4/N2/Ar/H2S/其他），
              归一化到 100%、惰性气累计、输出 H2/CO 比与有效气（CO+H2）占比。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 各组分体积分数 [%]，归一化即各项 ÷ 总和 × 100；惰性 = CO2+CH4+N2+Ar+H2S+其他。
  典型算例  : afCompPct = [45, 36, 15, 0.5, 2.0, 0.3, 0.1, 1.1] → 总和 100.0
              → 归一后不变；有效气 = 81 %；H2/CO = 36/45 = 0.800；惰性 = 19.0 %
  边界安全  : 8 组分逐项非有限与负值域闸；总和 > 0 域闸（防除零）；CO 分母单独判零；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；域外实值出口改写 0.0。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GasifSyngasH2CoCalc : BOOL
VAR_INPUT
    afCompPct : ARRAY[1..8] OF LREAL;   // 8 组分体积分数：1 CO/2 H2/3 CO2/4 CH4/5 N2/6 Ar/7 H2S/8 其他 [%] / Components
    fEps      : LREAL := 1.0E-6;        // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fTotalPct    : LREAL;               // 组分原始总和 [%] / Raw component sum
    fCoNormPct   : LREAL;               // 归一后 CO [%] / Normalised CO
    fH2NormPct   : LREAL;               // 归一后 H2 [%] / Normalised H2
    fH2CoRatio   : LREAL;               // H2/CO 比 [-] / H2 to CO ratio
    fInertPct    : LREAL;               // 惰性气合计 [%] / Inert sum
    fEffectivePct: LREAL;               // 有效气（CO+H2）[%] / Effective gas
    bValid       : BOOL;                // 结果有效回执 [-] / Result validity receipt
    bBadInput    : BOOL;                // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId       : UINT;                // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;    // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;    // 入参域闸 [-] / Domain gate
    _fTotal  : LREAL;   // 总和中间量 [%] / Intermediate sum
    _fCo     : LREAL;   // 归一 CO 中间量 [%] / Intermediate normalised CO
    _fH2     : LREAL;   // 归一 H2 中间量 [%] / Intermediate normalised H2
    _fRatio  : LREAL;   // H2/CO 中间量 [-] / Intermediate ratio
    _fInert  : LREAL;   // 惰性中间量 [%] / Intermediate inert sum
    _fEff    : LREAL;   // 有效气中间量 [%] / Intermediate effective gas
    _i       : INT;     // 组分遍历索引 [项] / Component index
    _bOutFin : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GSH_PCT : LREAL := 100.0;   // 归一化百分比基数 [%] / Normalisation base
END_VAR

(* 段 1 · 8 组分逐项非有限与负值域闸（正向索引） *)
_fTotal := 0.0;
_bFin := (fEps = fEps);
FOR _i := 1 TO 8 DO
    IF (afCompPct[_i] <> afCompPct[_i]) THEN
        _bFin := FALSE;
    END_IF
    IF afCompPct[_i] < 0.0 THEN
        _bFin := FALSE;
    END_IF
    _fTotal := _fTotal + afCompPct[_i];
END_FOR
(* 段 2 · 域闸：总和必须为正（归一化分母）且不超 200%（防重复计量） *)
_bDom := (_fTotal > fEps) AND (_fTotal <= 200.0);

(* 段 3 · 主算式 *)
_fCo := 0.0;  _fH2 := 0.0;  _fRatio := 0.0;  _fInert := 0.0;  _fEff := 0.0;
IF _bFin AND _bDom THEN
    _fCo    := afCompPct[1] * DL_GSH_PCT / _fTotal;                   // 归一 CO [%]
    _fH2    := afCompPct[2] * DL_GSH_PCT / _fTotal;                   // 归一 H2 [%]
    _fInert := (afCompPct[3] + afCompPct[4] + afCompPct[5] + afCompPct[6]
               + afCompPct[7] + afCompPct[8]) * DL_GSH_PCT / _fTotal; // 惰性合计 [%]
    _fEff   := _fCo + _fH2;                                           // 有效气 [%]
    IF afCompPct[1] > fEps THEN
        _fRatio := _fH2 / _fCo;                                       // H2/CO，分母已闸
    ELSE
        _fRatio := 0.0;                                               // CO 为零 → 比值不可定义，给 0
    END_IF
END_IF

(* 段 4 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fCo <> _fCo) OR (_fH2 <> _fH2) OR (_fRatio <> _fRatio)
             OR (_fInert <> _fInert) OR (_fEff <> _fEff) OR (_fTotal <> _fTotal)))
            AND (NOT (((_fCo - _fCo) <> (_fCo - _fCo))
                  OR ((_fH2 - _fH2) <> (_fH2 - _fH2))
                  OR ((_fRatio - _fRatio) <> (_fRatio - _fRatio))
                  OR ((_fInert - _fInert) <> (_fInert - _fInert))
                  OR ((_fEff - _fEff) <> (_fEff - _fEff))));

(* 段 5 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fTotalPct     := _fTotal;
    fCoNormPct    := _fCo;
    fH2NormPct    := _fH2;
    fH2CoRatio    := _fRatio;
    fInertPct     := _fInert;
    fEffectivePct := _fEff;
    bValid        := TRUE;
ELSE
    fTotalPct     := 0.0;
    fCoNormPct    := 0.0;
    fH2NormPct    := 0.0;
    fH2CoRatio    := 0.0;
    fInertPct     := 0.0;
    fEffectivePct := 0.0;
    bValid        := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GasifSyngasH2CoCalc := bValid;
END_FUNCTION
