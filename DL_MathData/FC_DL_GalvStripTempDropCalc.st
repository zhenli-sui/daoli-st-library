(*
  Component : FC_DL_GalvStripTempDropCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C1
  Function  : 带钢自炉鼻至锌锅的辐射加对流温降计算与入锅温度校核（单位换算型）。
              线性化综合换热：ΔT = 2 × h × (W × L) × (Ts - Tc) / (m_dot × Cp)，
              m_dot = ρ × W × t × v [kg/s]；两侧换热（2×）；长度 L 与面积同源故不引入额外经验项。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : ρ 钢 7850 kg/m3；t 由 mm 转 m（1 mm = 0.001 m，1 µm = 0.001 mm）；
              h 综合换热系数 W/(m2·K)；Cp 500 J/(kg·K)。
  典型算例  : fStripWidthM=1.2、fThickMm=1.0、fSpeedMps=2.0、fLenM=4.0、fStripTempC=650、
              fChamberTempC=500、fHCoefWm2K=15、fCpJKgK=500
              → m_dot = 7850×1.2×0.001×2.0 = 18.84 kg/s；A = 4.8 m2
              → ΔT = 2×15×4.8×150/(18.84×500) = 21600/9420 = 2.29 K
              → 入锅温度 = 650 - 2.29 = 647.71 ℃；校核下限 455 ℃ → 通过
  边界安全  : 宽 / 厚 / 线速 / 长度 / Cp 五处正域闸（分母防零）；入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；
              温降为负（升温不可能）时夹 0 并置信息级 bSignClamped；出口不伪造温度。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GalvStripTempDropCalc : BOOL
VAR_INPUT
    fStripWidthM   : LREAL := 1.2;     // 带钢宽度 [m] / Strip width
    fThickMm       : LREAL := 1.0;     // 带钢厚度 [mm] / Strip thickness
    fSpeedMps      : LREAL := 2.0;     // 带钢线速 [m/s] / Strip speed
    fLenM          : LREAL := 4.0;     // 炉鼻至锌锅距离 [m] / Travel length
    fStripTempC    : LREAL := 650.0;   // 出炉带钢温度 [℃] / Strip temperature at furnace exit
    fChamberTempC  : LREAL := 500.0;   // 炉腔环境温度 [℃] / Chamber temperature
    fHCoefWm2K     : LREAL := 15.0;    // 综合换热系数 [W/(m2·K)] / Combined heat transfer coefficient
    fCpJKgK        : LREAL := 500.0;   // 带钢比热 [J/(kg·K)] / Strip specific heat
    fPotMinTempC   : LREAL := 455.0;   // 入锅温度下限校核值 [℃] / Minimum pot entry temperature
    fEps           : LREAL := 1.0E-6;  // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fMassFlowKgs : LREAL;              // 带钢质量流量 [kg/s] / Strip mass flow
    fAreaM2      : LREAL;              // 换热面积（单面）[m2] / Heat transfer area per side
    fDropK       : LREAL;              // 温降 [K] / Temperature drop
    fPotTempC    : LREAL;              // 预测入锅温度 [℃] / Predicted pot entry temperature
    bTempOk      : BOOL;               // 入锅温度校核通过 [-] / Pot entry temperature check
    bSignClamped : BOOL;               // 温降为负被夹 0（信息级）[-] / Negative drop clamped to zero
    bValid       : BOOL;               // 结果有效回执 [-] / Result validity receipt
    bBadInput    : BOOL;               // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId       : UINT;               // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;    // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;    // 入参域闸 [-] / Domain gate
    _fMDot   : LREAL;   // 质量流量中间量 [kg/s] / Intermediate mass flow
    _fArea   : LREAL;   // 面积中间量 [m2] / Intermediate area
    _fQ      : LREAL;   // 换热功率中间量 [W] / Intermediate heat rate
    _fDrop   : LREAL;   // 温降中间量 [K] / Intermediate drop
    _fPot    : LREAL;   // 入锅温度中间量 [℃] / Intermediate pot temperature
    _bOk     : BOOL;    // 校核中间标志 [-] / Intermediate check flag
    _bClamp  : BOOL;    // 符号夹取标志 [-] / Sign clamp flag
    _bOutFin : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GST_RHO_STEEL : LREAL := 7850.0;   // 钢密度 [kg/m3] / Steel density
    DL_GST_MM2M      : LREAL := 0.001;    // 毫米到米 [m/mm] / Millimetres to metres
    DL_GST_TWO_SIDE  : LREAL := 2.0;      // 双面换热系数 [-] / Both sides factor
END_VAR

(* 段 1 · 入参非有限闸（全部 10 个浮点入参） *)
_bFin := (NOT ((fStripWidthM <> fStripWidthM) OR (fThickMm <> fThickMm) OR (fSpeedMps <> fSpeedMps)
          OR (fLenM <> fLenM) OR (fStripTempC <> fStripTempC) OR (fChamberTempC <> fChamberTempC)
          OR (fHCoefWm2K <> fHCoefWm2K) OR (fCpJKgK <> fCpJKgK) OR (fPotMinTempC <> fPotMinTempC)
          OR (fEps <> fEps)))
        AND (NOT (((fStripWidthM - fStripWidthM) <> (fStripWidthM - fStripWidthM))
              OR ((fThickMm - fThickMm) <> (fThickMm - fThickMm))
              OR ((fSpeedMps - fSpeedMps) <> (fSpeedMps - fSpeedMps))
              OR ((fLenM - fLenM) <> (fLenM - fLenM))
              OR ((fStripTempC - fStripTempC) <> (fStripTempC - fStripTempC))
              OR ((fChamberTempC - fChamberTempC) <> (fChamberTempC - fChamberTempC))
              OR ((fHCoefWm2K - fHCoefWm2K) <> (fHCoefWm2K - fHCoefWm2K))
              OR ((fCpJKgK - fCpJKgK) <> (fCpJKgK - fCpJKgK))
              OR ((fPotMinTempC - fPotMinTempC) <> (fPotMinTempC - fPotMinTempC))
              OR ((fEps - fEps) <> (fEps - fEps))));
_bDom := (fStripWidthM > fEps) AND (fThickMm > fEps) AND (fSpeedMps > fEps)
         AND (fLenM > fEps) AND (fCpJKgK > fEps) AND (fHCoefWm2K > 0.0)
         AND (fStripTempC > fChamberTempC);

(* 段 2 · 主算式 *)
_fMDot := 0.0;  _fArea := 0.0;  _fQ := 0.0;  _fDrop := 0.0;  _fPot := 0.0;
_bOk := FALSE;  _bClamp := FALSE;
IF _bFin AND _bDom THEN
    _fMDot := DL_GST_RHO_STEEL * fStripWidthM * (fThickMm * DL_GST_MM2M) * fSpeedMps;  // [kg/s]
    _fArea := fStripWidthM * fLenM;                                                    // [m2]
    _fQ    := DL_GST_TWO_SIDE * fHCoefWm2K * _fArea * (fStripTempC - fChamberTempC);   // [W]
    IF _fMDot > fEps THEN
        _fDrop := _fQ / (_fMDot * fCpJKgK);                                            // 温降 [K]，分母已闸
    ELSE
        _fDrop := 0.0;
    END_IF
    IF _fDrop < 0.0 THEN
        _fDrop := 0.0;                          // 物理上不存在升温（对流反向时夹 0）
        _bClamp := TRUE;
    END_IF
    _fPot := fStripTempC - _fDrop;              // 入锅温度 [℃]
    _bOk  := _fPot >= fPotMinTempC;             // 校核判据取原始计算值（未再夹取）
END_IF

(* 段 3 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fMDot <> _fMDot) OR (_fArea <> _fArea) OR (_fQ <> _fQ)
             OR (_fDrop <> _fDrop) OR (_fPot <> _fPot)))
            AND (NOT (((_fMDot - _fMDot) <> (_fMDot - _fMDot))
                  OR ((_fArea - _fArea) <> (_fArea - _fArea))
                  OR ((_fQ - _fQ) <> (_fQ - _fQ))
                  OR ((_fDrop - _fDrop) <> (_fDrop - _fDrop))
                  OR ((_fPot - _fPot) <> (_fPot - _fPot))));

(* 段 4 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fMassFlowKgs := _fMDot;
    fAreaM2      := _fArea;
    fDropK       := _fDrop;
    fPotTempC    := _fPot;
    bTempOk      := _bOk;
    bSignClamped := _bClamp;
    bValid       := TRUE;
ELSE
    fMassFlowKgs := 0.0;
    fAreaM2      := 0.0;
    fDropK       := 0.0;
    fPotTempC    := 0.0;
    bTempOk      := FALSE;
    bSignClamped := FALSE;
    bValid       := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GalvStripTempDropCalc := bValid;
END_FUNCTION
