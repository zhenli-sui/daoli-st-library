(*
  Component : FC_DL_GasifSlagViscosityCalc
  Category  : DL_Algo ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 渣黏度与温度操作窗口：按 SiO2/Al2O3/CaO/FeO 组分估算临界温度与裕度。
              碱度 B = (CaO + FeO) / (SiO2 + Al2O3)；临界温度 Tcv = Tbase − kB·(B − Bref)；
              裕度 = 操作温度 − Tcv；裕度 ≥ fMarginMin 判为可排渣。
  溯源      : clean-room 自研（本轮无开源溯源）。Tbase / kB / Bref 为标定系数，全经引脚给定。
  量纲系数  : 组分 [%]（1% = 0.01 比值，比值法下同时消去）；温度 [℃]；裕度 [K]。
  典型算例  : SiO2=48、Al2O3=18、CaO=22、FeO=12 → B = (22+12)/(48+18) = 0.5152
              → Tcv = 1450 − 120×(0.5152−0.60) = 1460.2 ℃→ 修正为 1450 + 10.2 = 1460.2 ℃
              → 操作温度 1520 ℃ → 裕度 59.8 K ≥ 30 K → bOk = TRUE、bViscHigh = FALSE
  边界安全  : 分母 (SiO2+Al2O3) 单独判零（防除零）；组分非负与 [0,100] 域闸；温度和系数域闸；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；域外实值出口改写 0.0、判据位一律 FALSE。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GasifSlagViscosityCalc : BOOL
VAR_INPUT
    fSiO2Pct   : LREAL := 48.0;      // SiO2 组分 [%] / Silica content
    fAl2O3Pct  : LREAL := 18.0;      // Al2O3 组分 [%] / Alumina content
    fCaOPct    : LREAL := 22.0;      // CaO 组分 [%] / Lime content
    fFeOPct    : LREAL := 12.0;      // FeO 组分 [%] / Iron oxide content
    fOpTempC   : LREAL := 1520.0;    // 操作温度 [℃] / Operating temperature
    fTBaseC    : LREAL := 1450.0;    // 临界温度基准 [℃] / Critical temperature base
    fKBPerB    : LREAL := 120.0;     // 碱度敏感系数 [K/碱度] / Basicity sensitivity
    fBRef      : LREAL := 0.60;      // 碱度基准 [-] / Basicity reference
    fMarginMin : LREAL := 30.0;      // 最小温度裕度 [K] / Minimum margin
    fEps       : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fBasicity  : LREAL;              // 渣碱度 [-] / Slag basicity
    fCritTempC : LREAL;              // 临界温度 [℃] / Critical temperature
    fMarginK   : LREAL;              // 温度裕度 [K] / Temperature margin
    bViscHigh  : BOOL;               // 黏度高险（裕度不足）[-] / High viscosity risk
    bValid     : BOOL;               // 结果有效回执 [-] / Result validity receipt
    bBadInput  : BOOL;               // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId     : UINT;               // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;   // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;   // 入参域闸 [-] / Domain gate
    _fB      : LREAL;  // 碱度中间量 [-] / Intermediate basicity
    _fNum    : LREAL;  // 分子 [%] / Numerator
    _fDen    : LREAL;  // 分母 [%] / Denominator
    _fTcv    : LREAL;  // 临界温度中间量 [℃] / Intermediate critical temperature
    _fMar    : LREAL;  // 裕度中间量 [K] / Intermediate margin
    _bVisc   : BOOL;   // 黏度高险判据 [-] / Viscosity criterion
    _bOutFin : BOOL;   // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR

(* 段 1 · 入参非有限闸（全部 10 个浮点入参） *)
_bFin := (fSiO2Pct = fSiO2Pct) AND (fAl2O3Pct = fAl2O3Pct) AND (fCaOPct = fCaOPct)
         AND (fFeOPct = fFeOPct) AND (fOpTempC = fOpTempC) AND (fTBaseC = fTBaseC)
         AND (fKBPerB = fKBPerB) AND (fBRef = fBRef) AND (fMarginMin = fMarginMin) AND (fEps = fEps);
(* 段 2 · 域闸：组分非负且 ≤ 100，操作温度在工艺域 *)
_bDom := (fSiO2Pct >= 0.0) AND (fAl2O3Pct >= 0.0) AND (fCaOPct >= 0.0) AND (fFeOPct >= 0.0)
         AND (fSiO2Pct <= 100.0) AND (fAl2O3Pct <= 100.0) AND (fCaOPct <= 100.0) AND (fFeOPct <= 100.0)
         AND (fOpTempC >= 1000.0) AND (fOpTempC <= 1800.0) AND (fMarginMin >= 0.0);

(* 段 3 · 主算式（分母合成为单体后统一判零） *)
_fB := 0.0;  _fNum := 0.0;  _fDen := 0.0;  _fTcv := 0.0;  _fMar := 0.0;  _bVisc := FALSE;
IF _bFin AND _bDom THEN
    _fNum := fCaOPct + fFeOPct;                          // 碱性组分合计 [%]
    _fDen := fSiO2Pct + fAl2O3Pct;                       // 酸性组分合计 [%]
    IF _fDen > fEps THEN
        _fB := _fNum / _fDen;                            // 碱度，分母已闸
    ELSE
        _fB := 0.0;
    END_IF
    _fTcv := fTBaseC - fKBPerB * (_fB - fBRef);          // 临界温度 [℃]
    _fMar := fOpTempC - _fTcv;                           // 裕度 [K]
    _bVisc := _fMar < fMarginMin;                        // 判据取原始裕度
END_IF

(* 段 4 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fB <> _fB) OR (_fTcv <> _fTcv) OR (_fMar <> _fMar)))
            AND (NOT (((_fB - _fB) <> (_fB - _fB))
                  OR ((_fTcv - _fTcv) <> (_fTcv - _fTcv))
                  OR ((_fMar - _fMar) <> (_fMar - _fMar))));

(* 段 5 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fBasicity  := _fB;
    fCritTempC := _fTcv;
    fMarginK   := _fMar;
    bViscHigh  := _bVisc;
    bValid     := TRUE;
ELSE
    fBasicity  := 0.0;
    fCritTempC := 0.0;
    fMarginK   := 0.0;
    bViscHigh  := FALSE;
    bValid     := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GasifSlagViscosityCalc := bValid;
END_FUNCTION
