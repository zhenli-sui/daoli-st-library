(*
  Component : FC_DL_BofOffGasHeatCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 由转炉煤气 CO / CO2 / H2 / O2 组分与流量折算 CO 当量、低位热值与可回收判据。
              CO 当量 = CO% + H2%（H2 计入可燃当量）；热值 = CO 当量 × 12.6 MJ/Nm3；
              回收热功率 [kW] = 流量 × CO 当量比值 × 12.6 × 1000 / 3600。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : CO 低位热值 12.6 MJ/Nm3；1 MJ/h = 0.277778 kW；COeq 百分比 → 比值 ×0.01。
              可回收域：COeq ≥ 25%、O2 < 1.0%（防爆）、流量 ≥ 3000 Nm3/h。
  典型算例  : fFlowNm3h=20000、fCoPct=45、fCo2Pct=12、fH2Pct=1.0、fO2Pct=0.4
              → COeq = 46.0 % → fLhvMjNm3 = 46×0.01×12.6 = 5.796 MJ/Nm3
              → fHeatKw = 20000×0.46×12.6×0.277778 = 32200 kW
              → O2 0.4% < 1.0% 且 COeq 46 ≥ 25 且流量够 → bRecoverable = TRUE
  边界安全  : 组分隶属 [0,100] 域闸；流量非负域闸；入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；
              O2 超限判据与可回收出口同源于原始 O2 值（R24 不做先夹后判）。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_BofOffGasHeatCalc : BOOL
VAR_INPUT
    fFlowNm3h    : LREAL := 20000.0;  // 煤气流量 [Nm3/h] / Off-gas flow
    fCoPct       : LREAL := 45.0;     // CO 体积组分 [%] / CO volume fraction
    fCo2Pct      : LREAL := 12.0;     // CO2 体积组分 [%] / CO2 volume fraction
    fH2Pct       : LREAL := 1.0;      // H2 体积组分 [%] / H2 volume fraction
    fO2Pct       : LREAL := 0.4;      // O2 体积组分 [%] / O2 volume fraction
    fCoMinPct    : LREAL := 25.0;     // 可回收 CO 当量下限 [%] / Recoverable COeq lower limit
    fO2MaxPct    : LREAL := 1.0;      // 可回收 O2 上限（防爆）[%] / Recoverable O2 upper limit
    fFlowMinNm3h : LREAL := 3000.0;   // 可回收最小流量 [Nm3/h] / Recoverable minimum flow
    fEps         : LREAL := 1.0E-6;   // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fCoEqPct     : LREAL;             // CO 当量（CO+H2）[%] / CO equivalent fraction
    fLhvMjNm3    : LREAL;             // 煤气低位热值 [MJ/Nm3] / Lower heating value
    fHeatKw      : LREAL;             // 可回收热功率 [kW] / Recoverable thermal power
    bRecoverable : BOOL;              // 可回收判据（组分 + 防爆 + 流量三条件）[-] / Recovery permission
    bValid       : BOOL;              // 结果有效回执 [-] / Result validity receipt
    bBadInput    : BOOL;              // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId       : UINT;              // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bNaN    : BOOL;    // 入参 NaN 集合判据 [-] / NaN detection
    _bInf    : BOOL;    // 入参 Inf 集合判据 [-] / Inf detection
    _bFin    : BOOL;    // 入参有限性闸 [-] / Input finiteness gate
    _bDom    : BOOL;    // 组分与流量域闸 [-] / Fraction and flow domain gate
    _fCoEq   : LREAL;   // CO 当量中间量 [%] / Intermediate CO equivalent
    _fLhv    : LREAL;   // 热值中间量 [MJ/Nm3] / Intermediate heating value
    _fHeat   : LREAL;   // 热功率中间量 [kW] / Intermediate thermal power
    _bRecov  : BOOL;    // 可回收中间判据 [-] / Intermediate recovery criterion
    _bOutFin : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_BOG_LHV_CO  : LREAL := 12.6;             // CO 低位热值 [MJ/Nm3] / CO lower heating value
    DL_BOG_PCT2R   : LREAL := 0.01;             // 百分比到比值 [-] / Percent to ratio
    DL_BOG_MJH2KW  : LREAL := 0.277777777778;   // MJ/h 到 kW 系数 [kW·h/MJ] / Megajoule per hour to kilowatt
END_VAR

(* 段 1 · 入参非有限闸：显式枚举全部 9 个浮点入参 *)
_bNaN := (fFlowNm3h <> fFlowNm3h) OR (fCoPct <> fCoPct) OR (fCo2Pct <> fCo2Pct)
         OR (fH2Pct <> fH2Pct) OR (fO2Pct <> fO2Pct) OR (fCoMinPct <> fCoMinPct)
         OR (fO2MaxPct <> fO2MaxPct) OR (fFlowMinNm3h <> fFlowMinNm3h) OR (fEps <> fEps);
_bInf := ((fFlowNm3h - fFlowNm3h) <> (fFlowNm3h - fFlowNm3h))
         OR ((fCoPct - fCoPct) <> (fCoPct - fCoPct))
         OR ((fCo2Pct - fCo2Pct) <> (fCo2Pct - fCo2Pct))
         OR ((fH2Pct - fH2Pct) <> (fH2Pct - fH2Pct))
         OR ((fO2Pct - fO2Pct) <> (fO2Pct - fO2Pct))
         OR ((fCoMinPct - fCoMinPct) <> (fCoMinPct - fCoMinPct))
         OR ((fO2MaxPct - fO2MaxPct) <> (fO2MaxPct - fO2MaxPct))
         OR ((fFlowMinNm3h - fFlowMinNm3h) <> (fFlowMinNm3h - fFlowMinNm3h))
         OR ((fEps - fEps) <> (fEps - fEps));
_bFin := (NOT _bNaN) AND (NOT _bInf);
(* 组分隶属 [0,100]；流量 ≥ 0；限值非负且未倒置（CO 下限 < 100% 保证可达） *)
_bDom := (fCoPct >= 0.0) AND (fCoPct <= 100.0) AND (fCo2Pct >= 0.0) AND (fCo2Pct <= 100.0)
         AND (fH2Pct >= 0.0) AND (fH2Pct <= 100.0) AND (fO2Pct >= 0.0) AND (fO2Pct <= 100.0)
         AND (fFlowNm3h >= 0.0) AND (fFlowMinNm3h >= 0.0) AND (fO2MaxPct > fEps)
         AND (fCoMinPct > 0.0) AND (fCoMinPct < 100.0)
         AND ((fCoPct + fCo2Pct + fH2Pct + fO2Pct) <= 100.0);

(* 段 2 · 主算式 *)
IF _bFin AND _bDom THEN
    _fCoEq := fCoPct + fH2Pct;                                             // CO 当量 [%]
    _fLhv  := _fCoEq * DL_BOG_PCT2R * DL_BOG_LHV_CO;                       // 低位热值 [MJ/Nm3]
    _fHeat := fFlowNm3h * _fCoEq * DL_BOG_PCT2R * DL_BOG_LHV_CO * DL_BOG_MJH2KW;  // 热功率 [kW]
    (* 可回收：三条件与门，判据取原始值（未夹量程）*)
    _bRecov := (_fCoEq >= fCoMinPct) AND (fO2Pct < fO2MaxPct) AND (fFlowNm3h >= fFlowMinNm3h);
ELSE
    _fCoEq  := 0.0;
    _fLhv   := 0.0;
    _fHeat  := 0.0;
    _bRecov := FALSE;
END_IF

(* 段 3 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fCoEq <> _fCoEq) OR (_fLhv <> _fLhv) OR (_fHeat <> _fHeat)))
            AND (NOT (((_fCoEq - _fCoEq) <> (_fCoEq - _fCoEq))
                  OR ((_fLhv - _fLhv) <> (_fLhv - _fLhv))
                  OR ((_fHeat - _fHeat) <> (_fHeat - _fHeat))));

(* 段 4 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fCoEqPct     := _fCoEq;
    fLhvMjNm3    := _fLhv;
    fHeatKw      := _fHeat;
    bRecoverable := _bRecov;
    bValid       := TRUE;
ELSE
    fCoEqPct     := 0.0;              // 故障安全侧：实值改写 0.0，可回收置假
    fLhvMjNm3    := 0.0;
    fHeatKw      := 0.0;
    bRecoverable := FALSE;
    bValid       := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_BofOffGasHeatCalc := bValid;
END_FUNCTION
