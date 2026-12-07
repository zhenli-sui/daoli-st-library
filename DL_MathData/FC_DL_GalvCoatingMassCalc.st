(*
  Component : FC_DL_GalvCoatingMassCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 气刀抹拭镀层重量模型：按线速、气刀压力、刀唇间隙与带钢宽度折算双面克重 [g/m2]。
              经验式（线性化，避免幂运算）：C = K · P / (S · G)，P [kPa]、S [m/min]、G [mm]；
              宽度只影响总锌流量 [kg/h]，不影响单面克重。
  溯源      : clean-room 自研（本轮无开源溯源）。K 为本件唯一经验系数，可由引脚改写标定。
  量纲系数  : K = 54 [g·m/(m2·kPa·min·mm)] 经现场标定；
              总锌量 [kg/h] = C[g/m2] × 2 面 × 宽度[m] × 线速[m/min] × 60[min/h] / 1000[g/kg]；
              括号内量纲链：g/m2 × m × m/min × min/h = g/h，故唯一除数为 1000（R102-1）。
  典型算例  : fPressKpa=40、fLineSpeedMpm=120、fGapMm=0.30、fStripWidthM=1.2、fKCoef=54
              → C = 54×40/(120×0.30) = 2160/36 = 60 g/m2（单面）
              → 双面 = 120 g/m2；总锌量 = 60×2×1.2×120×60/1000 = 1036.8 kg/h
              → 校验向量（每千米带钢口径）：60 g/m2 × 1.2 m × 1000 m × 2 面 = 144 000 g = 144 kg
  边界安全  : 线速 / 间隙 / 压力 三处正域闸防除零；宽度正域闸；K 正域闸；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；域外实值出口改写 0.0。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GalvCoatingMassCalc : BOOL
VAR_INPUT
    fPressKpa     : LREAL := 40.0;     // 气刀压力 [kPa] / Air knife pressure
    fLineSpeedMpm : LREAL := 120.0;    // 机组线速 [m/min] / Line speed
    fGapMm        : LREAL := 0.30;     // 刀唇间隙 [mm] / Knife lip gap
    fStripWidthM  : LREAL := 1.2;      // 带钢宽度 [m] / Strip width
    fKCoef        : LREAL := 54.0;     // 抹拭经验系数 [g·m/(m2·kPa·min·mm)] / Empirical wiping coefficient
    fEps          : LREAL := 1.0E-6;   // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fCoatingGm2  : LREAL;              // 单面镀层克重 [g/m2] / Coating mass per side
    fTwoSideGm2  : LREAL;              // 双面镀层克重 [g/m2] / Coating mass both sides
    fZincKgH     : LREAL;              // 锌耗流量 [kg/h] / Zinc consumption rate
    bValid       : BOOL;               // 结果有效回执 [-] / Result validity receipt
    bBadInput    : BOOL;               // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId       : UINT;               // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;    // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;    // 入参域闸 [-] / Domain gate
    _fC      : LREAL;   // 单面克重中间量 [g/m2] / Intermediate coating mass
    _fTwo    : LREAL;   // 双面克重中间量 [g/m2] / Intermediate two-side mass
    _fZinc   : LREAL;   // 锌耗中间量 [kg/h] / Intermediate zinc consumption
    _fDen    : LREAL;   // 分母中间量 [m/min·mm] / Intermediate denominator
    _bOutFin : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GCM_G2KG : LREAL := 1.0E-3;   // g → kg 换算系数 [kg/g] / Grams to kilograms
    DL_GCM_MIN2H: LREAL := 60.0;     // min 到 h 系数 [min/h] / Minutes to hours
    DL_GCM_SIDES: LREAL := 2.0;      // 双面系数 [-] / Both sides factor
END_VAR

(* 段 1 · 入参非有限闸（全部 6 个浮点入参） *)
_bFin := (NOT ((fPressKpa <> fPressKpa) OR (fLineSpeedMpm <> fLineSpeedMpm) OR (fGapMm <> fGapMm)
          OR (fStripWidthM <> fStripWidthM) OR (fKCoef <> fKCoef) OR (fEps <> fEps)))
        AND (NOT (((fPressKpa - fPressKpa) <> (fPressKpa - fPressKpa))
              OR ((fLineSpeedMpm - fLineSpeedMpm) <> (fLineSpeedMpm - fLineSpeedMpm))
              OR ((fGapMm - fGapMm) <> (fGapMm - fGapMm))
              OR ((fStripWidthM - fStripWidthM) <> (fStripWidthM - fStripWidthM))
              OR ((fKCoef - fKCoef) <> (fKCoef - fKCoef))
              OR ((fEps - fEps) <> (fEps - fEps))));
_bDom := (fPressKpa > fEps) AND (fLineSpeedMpm > fEps) AND (fGapMm > fEps)  // 三处分母正域
         AND (fStripWidthM > fEps) AND (fKCoef > fEps);

(* 段 2 · 主算式：分母先合成为单个有类型变量再除（判零面收敛为一处） *)
_fC := 0.0;  _fTwo := 0.0;  _fZinc := 0.0;  _fDen := 0.0;
IF _bFin AND _bDom THEN
    _fDen := fLineSpeedMpm * fGapMm;                       // 分母 [m/min·mm]，两因子均已正域闸
    IF _fDen > fEps THEN
        _fC := fKCoef * fPressKpa / _fDen;                 // 单面克重 [g/m2]
    ELSE
        _fC := 0.0;
    END_IF
    _fTwo  := _fC * DL_GCM_SIDES;                          // 双面克重 [g/m2]
    _fZinc := _fC * DL_GCM_SIDES * fStripWidthM * fLineSpeedMpm * DL_GCM_MIN2H * DL_GCM_G2KG;  // [kg/h]
END_IF

(* 段 3 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fC <> _fC) OR (_fTwo <> _fTwo) OR (_fZinc <> _fZinc)))
            AND (NOT (((_fC - _fC) <> (_fC - _fC))
                  OR ((_fTwo - _fTwo) <> (_fTwo - _fTwo))
                  OR ((_fZinc - _fZinc) <> (_fZinc - _fZinc))));

(* 段 4 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fCoatingGm2 := _fC;
    fTwoSideGm2 := _fTwo;
    fZincKgH    := _fZinc;
    bValid      := TRUE;
ELSE
    fCoatingGm2 := 0.0;
    fTwoSideGm2 := 0.0;
    fZincKgH    := 0.0;
    bValid      := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GalvCoatingMassCalc := bValid;
END_FUNCTION
