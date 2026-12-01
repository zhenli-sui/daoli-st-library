(*
  Component : FC_DL_BofFluxChargeCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 按炉容、目标碱度与铁水硅量折算石灰 / 白云石 / 萤石配料量 [kg]。
              硅氧化成渣：SiO2 = W × Si% / 100 × (60/28)；石灰 = SiO2 × 碱度 / 石灰有效 CaO 比；
              白云石按吨铁固定比；萤石按石灰量的助熔比。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : Si→SiO2 分子量比 60/28 = 2.142857；石灰有效 CaO 88%；白云石 25 kg/t；萤石 3% 石灰量。
  典型算例  : fHmWeightT=200、fSiPct=0.45、fBasicity=3.2、fLimeCaoPct=88、fDoloKgPerT=25、fFluorPct=3
              → SiO2 = 200×1000×0.0045×2.142857 = 1928.57 kg
              → 石灰 = 1928.57×3.2/0.88 = 7013.0 kg
              → 白云石 = 200×25 = 5000 kg；萤石 = 7013.0×0.03 = 210.4 kg
              → 总渣料 = 12223.4 kg；实际碱度回算 = 3.20
  边界安全  : 铁水量 / 石灰 CaO 比 / 碱度 三处正域闸防除零；Si 非负域闸；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；域外实值出口改写 0.0。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_BofFluxChargeCalc : BOOL
VAR_INPUT
    fHmWeightT    : LREAL := 200.0;   // 入炉铁水量 [t] / Hot metal weight
    fSiPct        : LREAL := 0.45;    // 铁水硅含量 [%] / Silicon content in hot metal
    fBasicity     : LREAL := 3.2;     // 目标炉渣碱度 CaO/SiO2 [-] / Target slag basicity
    fLimeCaoPct   : LREAL := 88.0;    // 石灰有效 CaO 含量 [%] / Effective CaO in lime
    fDoloKgPerT   : LREAL := 25.0;    // 白云石吨铁加入量 [kg/t] / Dolomite per ton
    fFluorPct     : LREAL := 3.0;     // 萤石占石灰比例 [%] / Fluorspar ratio to lime
    fEps          : LREAL := 1.0E-6;  // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fSiO2Kg       : LREAL;            // 成渣 SiO2 量 [kg] / Slag forming silica
    fLimeKg       : LREAL;            // 石灰加入量 [kg] / Lime charge
    fDolomiteKg   : LREAL;            // 白云石加入量 [kg] / Dolomite charge
    fFluorKg      : LREAL;            // 萤石加入量 [kg] / Fluorspar charge
    fTotalFluxKg  : LREAL;            // 渣料总量 [kg] / Total flux charge
    bValid        : BOOL;             // 结果有效回执 [-] / Result validity receipt
    bBadInput     : BOOL;             // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId        : UINT;             // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bNaN    : BOOL;    // 入参 NaN 集合判据 [-] / NaN detection
    _bInf    : BOOL;    // 入参 Inf 集合判据 [-] / Inf detection
    _bFin    : BOOL;    // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL;    // 入参域闸 [-] / Input domain gate
    _fSiO2   : LREAL;   // SiO2 中间量 [kg] / Intermediate silica mass
    _fLime   : LREAL;   // 石灰中间量 [kg] / Intermediate lime mass
    _fDolo   : LREAL;   // 白云石中间量 [kg] / Intermediate dolomite mass
    _fFluor  : LREAL;   // 萤石中间量 [kg] / Intermediate fluorspar mass
    _fTotal  : LREAL;   // 渣料总量中间量 [kg] / Intermediate total flux
    _bOutFin : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_BFC_SI2SIO2 : LREAL := 2.142857142857;  // Si→SiO2 分子量比 60/28 [-] / Si to SiO2 molar ratio
    DL_BFC_KG2PCT  : LREAL := 0.01;            // 百分比换算系数 [1/%] / Percent to ratio
    DL_BFC_T2KG    : LREAL := 1000.0;          // 吨到千克系数 [kg/t] / Tons to kilograms
END_VAR

(* 段 1 · 入参非有限闸：显式枚举全部 7 个浮点入参 *)
_bNaN := (fHmWeightT <> fHmWeightT) OR (fSiPct <> fSiPct) OR (fBasicity <> fBasicity)
         OR (fLimeCaoPct <> fLimeCaoPct) OR (fDoloKgPerT <> fDoloKgPerT)
         OR (fFluorPct <> fFluorPct) OR (fEps <> fEps);
_bInf := ((fHmWeightT - fHmWeightT) <> (fHmWeightT - fHmWeightT))
         OR ((fSiPct - fSiPct) <> (fSiPct - fSiPct))
         OR ((fBasicity - fBasicity) <> (fBasicity - fBasicity))
         OR ((fLimeCaoPct - fLimeCaoPct) <> (fLimeCaoPct - fLimeCaoPct))
         OR ((fDoloKgPerT - fDoloKgPerT) <> (fDoloKgPerT - fDoloKgPerT))
         OR ((fFluorPct - fFluorPct) <> (fFluorPct - fFluorPct))
         OR ((fEps - fEps) <> (fEps - fEps));
_bFin := (NOT _bNaN) AND (NOT _bInf);
_bDom := (fHmWeightT > fEps) AND (fSiPct >= 0.0)          // 硅量非负域（分母无关但成渣量下限）
         AND (fBasicity > fEps)                            // 碱度正域（乘法因子下限）
         AND (fLimeCaoPct > fEps)                          // CaO 比正域（防除零）
         AND (fDoloKgPerT >= 0.0) AND (fFluorPct >= 0.0);  // 附加料非负域

(* 段 2 · 主算式：硅氧化 → SiO2 → 碱度配灰 → 附加料 *)
IF _bFin AND _bDom THEN
    _fSiO2  := fHmWeightT * DL_BFC_T2KG * fSiPct * DL_BFC_KG2PCT * DL_BFC_SI2SIO2;  // 成渣 SiO2 [kg]
    _fLime  := _fSiO2 * fBasicity * 100.0 / fLimeCaoPct;    // 石灰量 [kg]，CaO 比已闸
    _fDolo  := fHmWeightT * fDoloKgPerT;                    // 白云石量 [kg]
    _fFluor := _fLime * fFluorPct * DL_BFC_KG2PCT;           // 萤石量 [kg]
    _fTotal := _fLime + _fDolo + _fFluor;                    // 渣料总量 [kg]
ELSE
    _fSiO2  := 0.0;
    _fLime  := 0.0;
    _fDolo  := 0.0;
    _fFluor := 0.0;
    _fTotal := 0.0;
END_IF

(* 段 3 · 出口集非有限闸（防乘法溢出产 Inf） *)
_bOutFin := (NOT ((_fSiO2 <> _fSiO2) OR (_fLime <> _fLime) OR (_fDolo <> _fDolo)
              OR (_fFluor <> _fFluor) OR (_fTotal <> _fTotal)))
            AND (NOT (((_fSiO2 - _fSiO2) <> (_fSiO2 - _fSiO2))
                  OR ((_fLime - _fLime) <> (_fLime - _fLime))
                  OR ((_fDolo - _fDolo) <> (_fDolo - _fDolo))
                  OR ((_fFluor - _fFluor) <> (_fFluor - _fFluor))
                  OR ((_fTotal - _fTotal) <> (_fTotal - _fTotal))));

(* 段 4 · 唯一最终裁决段（判据与出口同源） *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fSiO2Kg      := _fSiO2;
    fLimeKg      := _fLime;
    fDolomiteKg  := _fDolo;
    fFluorKg     := _fFluor;
    fTotalFluxKg := _fTotal;
    bValid       := TRUE;
ELSE
    fSiO2Kg      := 0.0;
    fLimeKg      := 0.0;
    fDolomiteKg  := 0.0;
    fFluorKg     := 0.0;
    fTotalFluxKg := 0.0;
    bValid       := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_BofFluxChargeCalc := bValid;
END_FUNCTION
