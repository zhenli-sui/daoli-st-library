(*
  Component : FC_DL_GrainAirflowPerTonCalc
  Category  : DL_MathData ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C1
  Function  : 单位通风量换算：总风量除粮堆质量 [m3/(h·t)] 与换气次数，含仓容几何换算。
              粮堆体积 = 仓容长 × 宽 × 装粮高度 × 装满系数；质量 = 体积 × 容重；
              单位风量 = 风量 / 质量；换气次数 = 风量 / 仓内自由空间（按孔隙率折算）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 长/宽/高 [m]；容重 [kg/m3]（小麦 750、稻谷 580）；1 t = 1000 kg；
              孔隙率 % → 比值 ×0.01；换气次数单位 [次/h]。
  典型算例  : 长 20 m、宽 12 m、装粮高 6 m、装满系数 0.95、容重 750 kg/m3、风量 30000 m3/h、孔隙率 40 %
              → 体积 = 20×12×6×0.95 = 1368 m3；质量 = 1026 t
              → 单位风量 = 30000/1026 = 29.24 m3/(h·t)；自由空间 = 1368×0.40 = 547.2 m3
              → 换气次数 = 30000/547.2 = 54.8 次/h
  边界安全  : 质量与自由空间两处分母正域闸（防除零）；几何与容重正域闸；装满系数 (0,1]；
              入参 ∪ 中间量 ∪ 出口三集合并集非有限双判；域外实值出口改写 0.0。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GrainAirflowPerTonCalc : BOOL
VAR_INPUT
    fLenM       : LREAL := 20.0;      // 仓房长度 [m] / Bin length
    fWidthM     : LREAL := 12.0;      // 仓房宽度 [m] / Bin width
    fGrainHtM   : LREAL := 6.0;       // 装粮高度 [m] / Grain depth
    fFillRatio  : LREAL := 0.95;      // 装满系数 [-] / Fill ratio
    fBulkDensKgM3 : LREAL := 750.0;   // 粮堆容重 [kg/m3] / Bulk density
    fAirM3h     : LREAL := 30000.0;   // 总通风量 [m3/h] / Total airflow
    fPorosityPct: LREAL := 40.0;      // 粮堆孔隙率 [%] / Porosity
    fEps        : LREAL := 1.0E-6;    // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    fVolumeM3   : LREAL;              // 粮堆体积 [m3] / Grain volume
    fMassT      : LREAL;              // 粮堆质量 [t] / Grain mass
    fAirPerTon  : LREAL;              // 单位通风量 [m3/(h·t)] / Airflow per ton
    fAirChange  : LREAL;              // 换气次数 [次/h] / Air changes per hour
    bValid      : BOOL;               // 结果有效回执 [-] / Result validity receipt
    bBadInput   : BOOL;               // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId      : UINT;               // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;    // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;    // 入参域闸 [-] / Domain gate
    _fVol    : LREAL;   // 体积中间量 [m3] / Intermediate volume
    _fMass   : LREAL;   // 质量中间量 [t] / Intermediate mass
    _fFree   : LREAL;   // 自由空间中间量 [m3] / Intermediate free space
    _fPerTon : LREAL;   // 单位风量中间量 [m3/(h·t)] / Intermediate per-ton airflow
    _fChange : LREAL;   // 换气次数中间量 [次/h] / Intermediate air changes
    _bOutFin : BOOL;    // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GAP_KG2T : LREAL := 0.001;   // 千克到吨 [t/kg] / Kilograms to tons
    DL_GAP_PCT2R: LREAL := 0.01;    // 百分比到比值 [-] / Percent to ratio
END_VAR

(* 段 1 · 入参非有限闸（全部 7 个浮点入参） *)
_bFin := (fLenM = fLenM) AND (fWidthM = fWidthM) AND (fGrainHtM = fGrainHtM)
         AND (fFillRatio = fFillRatio) AND (fBulkDensKgM3 = fBulkDensKgM3)
         AND (fAirM3h = fAirM3h) AND (fPorosityPct = fPorosityPct) AND (fEps = fEps);
(* 段 2 · 域闸 *)
_bDom := (fLenM > fEps) AND (fWidthM > fEps) AND (fGrainHtM > fEps)
         AND (fFillRatio > 0.0) AND (fFillRatio <= 1.0)
         AND (fBulkDensKgM3 > fEps) AND (fAirM3h >= 0.0)
         AND (fPorosityPct > 0.0) AND (fPorosityPct < 100.0);

(* 段 3 · 主算式（两处分母先合成再判零） *)
_fVol := 0.0;  _fMass := 0.0;  _fFree := 0.0;  _fPerTon := 0.0;  _fChange := 0.0;
IF _bFin AND _bDom THEN
    _fVol  := fLenM * fWidthM * fGrainHtM * fFillRatio;                    // 体积 [m3]
    _fMass := _fVol * fBulkDensKgM3 * DL_GAP_KG2T;                          // 质量 [t]
    _fFree := _fVol * fPorosityPct * DL_GAP_PCT2R;                          // 自由空间 [m3]
    IF _fMass > fEps THEN
        _fPerTon := fAirM3h / _fMass;                                       // 单位风量 [m3/(h·t)]
    ELSE
        _fPerTon := 0.0;
    END_IF
    IF _fFree > fEps THEN
        _fChange := fAirM3h / _fFree;                                       // 换气次数 [次/h]
    ELSE
        _fChange := 0.0;
    END_IF
END_IF

(* 段 4 · 出口集非有限闸 *)
_bOutFin := (NOT ((_fVol <> _fVol) OR (_fMass <> _fMass) OR (_fPerTon <> _fPerTon) OR (_fChange <> _fChange)))
            AND (NOT (((_fVol - _fVol) <> (_fVol - _fVol))
                  OR ((_fMass - _fMass) <> (_fMass - _fMass))
                  OR ((_fPerTon - _fPerTon) <> (_fPerTon - _fPerTon))
                  OR ((_fChange - _fChange) <> (_fChange - _fChange))));

(* 段 5 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    fVolumeM3  := _fVol;
    fMassT     := _fMass;
    fAirPerTon := _fPerTon;
    fAirChange := _fChange;
    bValid     := TRUE;
ELSE
    fVolumeM3  := 0.0;
    fMassT     := 0.0;
    fAirPerTon := 0.0;
    fAirChange := 0.0;
    bValid     := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GrainAirflowPerTonCalc := bValid;
END_FUNCTION
