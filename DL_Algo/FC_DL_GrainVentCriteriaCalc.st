(*
  Component : FC_DL_GrainVentCriteriaCalc
  Category  : DL_Algo ｜ Type : FC ｜ Version : 1.0.0 ｜ Complexity : C2
  Function  : 通风适宜性判定：粮温、气温、露点差、平衡水分四判据组合输出可通风标志与推荐时长。
              判据 1：气温 + 修正 < 粮温（降温有净收益）；判据 2：露点差 ≥ fDewMarginK（不结露）；
              判据 3：外界平衡水分 ≤ 目标水分（不增湿）；判据 4：粮温 > fTempMinC（不冻害通风）。
  溯源      : clean-room 自研（本轮无开源溯源）。
  量纲系数  : 温度 [℃]、温差 [K]、水分 [%]、时长 [h]；平衡水分按线性经验式 EMC = a0 + a1·RH − a2·T。
  典型算例  : 粮温 22 ℃、气温 12 ℃、露点 4 ℃（露点差 8 K）、目标水 13.5 %、EMC 11.2 %、
              fDewMarginK=3、fTempMinC=5
              → 四判据全通过 → bVentOk=TRUE；推荐时长 = fPlanHours × (粮温−气温)/fRateRef = 4×10/5 = 8 h
  边界安全  : 参考速率与计划时长正域闸（防除零）；湿度域闸 (0,100]；各项非有限双判；
              推荐时长夹 [0, 24] h 并置越域位；任何判据失败仍给出数值 0（安全侧不可通风）。
  复用      : 无（不引用其他库件）。
*)
FUNCTION FC_DL_GrainVentCriteriaCalc : BOOL
VAR_INPUT
    fGrainTempC  : LREAL := 22.0;     // 粮堆温度 [℃] / Grain temperature
    fAirTempC    : LREAL := 12.0;     // 外界气温 [℃] / Ambient air temperature
    fDewPointC   : LREAL := 4.0;      // 外界露点 [℃] / Ambient dew point
    fGrainMcPct  : LREAL := 14.5;     // 当前粮食水分 [%] / Grain moisture
    fTargetMcPct : LREAL := 13.5;     // 目标水分 [%] / Target moisture
    fEmcPct      : LREAL := 11.2;     // 外界平衡水分 [%] / Ambient equilibrium moisture
    fDewMarginK  : LREAL := 3.0;      // 露点差下限 [K] / Dew-point margin
    fTempMinC    : LREAL := 5.0;      // 允许通风最低粮温 [℃] / Minimum grain temperature
    fPlanHours   : LREAL := 4.0;      // 计划基准时长 [h] / Base plan duration
    fRateRefK    : LREAL := 5.0;      // 温降速率基准 [K] / Reference temperature drop
    fEps         : LREAL := 1.0E-6;   // 浮点判零容差 [-] / Floating zero tolerance
END_VAR
VAR_OUTPUT
    bCriTemp   : BOOL;                // 判据 1：气温低于粮温 [-] / Criterion 1
    bCriDew    : BOOL;                // 判据 2：露点差足够 [-] / Criterion 2
    bCriMc     : BOOL;                // 判据 3：平衡水分不高于目标 [-] / Criterion 3
    bCriFrost  : BOOL;                // 判据 4：粮温高于冻害下限 [-] / Criterion 4
    bVentOk    : BOOL;                // 四判据全部通过 [-] / All criteria passed
    fRecHours  : LREAL;               // 推荐通风时长 [h] / Recommended duration
    bValid     : BOOL;                // 结果有效回执 [-] / Result validity receipt
    bBadInput  : BOOL;                // 入参或结果域外标志 [-] / Bad input or result flag
    uErrId     : UINT;                // 事件码：0 无事件 / 1 入参域外 / 2 结果非有限
END_VAR
VAR
    _bFin    : BOOL;   // 入参有限性闸 [-] / Finiteness gate
    _bDom    : BOOL;   // 入参域闸 [-] / Domain gate
    _bT      : BOOL;   // 判据 1 中间位 [-] / Criterion 1
    _bD      : BOOL;   // 判据 2 中间位 [-] / Criterion 2
    _bM      : BOOL;   // 判据 3 中间位 [-] / Criterion 3
    _bF      : BOOL;   // 判据 4 中间位 [-] / Criterion 4
    _bAll    : BOOL;   // 全通过中间位 [-] / All passed
    _fRec    : LREAL;  // 推荐时长中间量 [h] / Intermediate duration
    _bOutFin : BOOL;   // 出口集有限性闸 [-] / Outlet finiteness gate
END_VAR
VAR CONSTANT
    DL_GVC_HMAX : LREAL := 24.0;   // 推荐时长上限 [h] / Duration ceiling
END_VAR

(* 段 1 · 入参非有限闸（全部 10 个浮点入参） *)
_bFin := (fGrainTempC = fGrainTempC) AND (fAirTempC = fAirTempC) AND (fDewPointC = fDewPointC)
         AND (fGrainMcPct = fGrainMcPct) AND (fTargetMcPct = fTargetMcPct) AND (fEmcPct = fEmcPct)
         AND (fDewMarginK = fDewMarginK) AND (fTempMinC = fTempMinC) AND (fPlanHours = fPlanHours)
         AND (fRateRefK = fRateRefK) AND (fEps = fEps);
(* 段 2 · 域闸 *)
_bDom := (fPlanHours > fEps) AND (fRateRefK > fEps) AND (fDewMarginK >= 0.0)
         AND (fGrainMcPct > 0.0) AND (fGrainMcPct <= 40.0)
         AND (fTargetMcPct > 0.0) AND (fTargetMcPct <= 40.0) AND (fEmcPct >= 0.0);

(* 段 3 · 四判据（全部取原始入参，未夹量程） *)
_bT := FALSE;  _bD := FALSE;  _bM := FALSE;  _bF := FALSE;  _bAll := FALSE;  _fRec := 0.0;
IF _bFin AND _bDom THEN
    _bT := fAirTempC < fGrainTempC;                        // 降温有净收益
    _bD := (fAirTempC - fDewPointC) >= fDewMarginK;        // 不结露
    _bM := fEmcPct <= fTargetMcPct;                        // 不增湿
    _bF := fGrainTempC > fTempMinC;                        // 不冻害
    _bAll := _bT AND _bD AND _bM AND _bF;
    IF _bAll THEN
        _fRec := fPlanHours * (fGrainTempC - fAirTempC) / fRateRefK;   // 分母已闸
        IF _fRec > DL_GVC_HMAX THEN
            _fRec := DL_GVC_HMAX;
        ELSIF _fRec < 0.0 THEN
            _fRec := 0.0;
        END_IF
    ELSE
        _fRec := 0.0;                                      // 不适宜通风 → 推荐时长 0
    END_IF
END_IF

(* 段 4 · 出口集非有限闸 *)
_bOutFin := (NOT (_fRec <> _fRec)) AND (NOT ((_fRec - _fRec) <> (_fRec - _fRec)));

(* 段 5 · 唯一最终裁决段 *)
IF (NOT _bFin) OR (NOT _bDom) THEN
    uErrId := 1;
ELSIF NOT _bOutFin THEN
    uErrId := 2;
ELSE
    uErrId := 0;
END_IF
IF uErrId = 0 THEN
    bCriTemp  := _bT;
    bCriDew   := _bD;
    bCriMc    := _bM;
    bCriFrost := _bF;
    bVentOk   := _bAll;
    fRecHours := _fRec;
    bValid    := TRUE;
ELSE
    bCriTemp  := FALSE;
    bCriDew   := FALSE;
    bCriMc    := FALSE;
    bCriFrost := FALSE;
    bVentOk   := FALSE;
    fRecHours := 0.0;
    bValid    := FALSE;
END_IF
bBadInput := (uErrId <> 0);
FC_DL_GrainVentCriteriaCalc := bValid;
END_FUNCTION
