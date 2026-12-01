(*==============================================================================
 * 组件名称 (Component)  : FB_DL_GreenLiquorCausticizingSeq
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 苛化 - 澄清 - 过滤三段时序与过量灰补加。六相闭环：
 *                         空闲 -> 苛化反应 -> 澄清 -> 过滤 -> 完成 / 故障。
 *                         出口 fLimeValveOut 为石灰乳投加阀位百分比，bSettleDone 为澄清
 *                         完成锁存位。
 *                         工艺背景：绿液（Na2CO3）加石灰乳转化为 NaOH 的苛化反应需要
 *                         足够的停留时间与灰量，苛化度低于 80 % 说明灰量不足，高于 88 %
 *                         则石灰过量会造成白液悬浮物升高与管道结垢。故本件按苛化度做
 *                         过量灰补加：苛化度未达下限时按差值比例补加石灰乳，达下限后
 *                         停止补加并转澄清；澄清必须驻留到悬浮物沉降，过滤才能不堵。
 * 入参表 (Inputs)       : fGreenLiquorFlow 绿液流量 [m3/h] ｜ fLimeDose 石灰乳流量 [kg/h]
 *                         fCausticity 苛化度 [%] ｜ bEnable 使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : fLimeValveOut 石灰乳阀位 [%] ｜ bSettleDone 澄清完成锁存 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9660 ~ 9679，本件专属)：
 *                         9660 信息级 苛化澄清过滤完成（eGcsDone 相置位）
 *                         9661 故障级 入参非有限（NaN / ±Inf）
 *                         9662 故障级 组态域越界（流量 / 灰量 / 苛化度超量程）
 *                         9663 故障级 苛化反应相超时（900 s）
 *                         9665 故障级 过滤相超时（900 s）
 *                         9666 故障级 苛化度低于 60 %（灰量严重不足）
 *                         9667 故障级 苛化度高于 90 %（石灰过量，结垢风险）
 *                         9668 故障级 绿液流量低于 20 m3/h（无法成床）
 *                         9669 故障级 石灰乳流量低于 50 kg/h（投加中断）
 *                         9670 故障级 出口量非有限
 *                         9671 故障级 非法相枚举
 *                         复位沿作用域：清锁存与澄清位 + 迁空闲相 + 清石灰乳阀位（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F4 族 33/40
 *============================================================================*)
TYPE E_DL_GcsCaustPhase :
(
    eGcsIdle      := 0,    // 空闲 / Idle
    eGcsCaust     := 1,    // 苛化反应 / Causticising reaction
    eGcsSettle    := 2,    // 澄清 / Clarification
    eGcsFilter    := 3,    // 过滤 / Filtration
    eGcsDone      := 4,    // 完成单拍 / Completed pulse phase
    eGcsFault     := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_GreenLiquorCausticizingSeq
VAR_INPUT
    fGreenLiquorFlow : LREAL;   // 绿液流量 [m3/h] / Green liquor flow [m3 per hour]
    fLimeDose        : LREAL;   // 石灰乳流量 [kg/h] / Lime milk flow [kg per hour]
    fCausticity      : LREAL;   // 苛化度 [%] / Causticity [percent]
    bEnable          : BOOL;    // 使能 [-] / Enable
    bReset           : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    fLimeValveOut : LREAL;             // 石灰乳阀位给定 [%] / Lime milk valve command [percent]
    bSettleDone   : BOOL;              // 澄清完成锁存 [-]/ Clarification completed latch
    eState        : E_DL_GcsCaustPhase; // 当前相 [-]/ Current phase
    bFault        : BOOL;              // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_GcsCaustPhase := E_DL_GcsCaustPhase.eGcsIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9660;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bSettL   : BOOL := FALSE;      // 澄清锁存位 [-] / Clarification latch
    _fValve   : LREAL := 0.0;       // 阀位意图 [%] / Valve command intent [percent]
    _fDeficit : LREAL := 0.0;       // 苛化度缺口 [%] / Causticity deficit [percent]
    _bDoneRpt : BOOL := FALSE;      // 完成单拍内部位 [-] / Internal done pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonCaust  : TON;                // 苛化相驻留计时器 / Causticising dwell timer
    tonSettle : TON;                // 澄清相驻留计时器 / Clarification dwell timer
    tonFilter : TON;                // 过滤相驻留计时器 / Filtration dwell timer
END_VAR
VAR CONSTANT
    DL_GCS_CAUS_LO   : LREAL := 80.0;    // 苛化度工艺下限 [%] / Causticity process floor
    DL_GCS_CAUS_HI   : LREAL := 88.0;    // 苛化度工艺上限 [%] / Causticity process ceiling
    DL_GCS_CAUS_MIN  : LREAL := 60.0;    // 苛化度跳车下限 [%] / Causticity trip floor
    DL_GCS_CAUS_MAX  : LREAL := 90.0;    // 苛化度跳车上限 [%] / Causticity trip ceiling
    DL_GCS_CAUS_RNG  : LREAL := 100.0;   // 苛化度量程上限 [%] / Causticity range ceiling
    DL_GCS_FLOW_MIN  : LREAL := 20.0;    // 绿液流量下限 [m3/h] / Green liquor flow floor
    DL_GCS_FLOW_MAX  : LREAL := 800.0;   // 绿液流量上限 [m3/h] / Green liquor flow ceiling
    DL_GCS_LIME_MIN  : LREAL := 50.0;    // 石灰乳流量下限 [kg/h] / Lime milk flow floor
    DL_GCS_LIME_MAX  : LREAL := 40000.0; // 石灰乳流量上限 [kg/h] / Lime milk flow ceiling
    DL_GCS_LIME_REF  : LREAL := 20000.0; // 石灰乳基准流量 [kg/h] / Lime milk reference flow
    DL_GCS_TRIM_K    : LREAL := 2.0;     // 缺口到阀位增益 [%/1%] / Deficit to valve gain
    DL_GCS_VALVE_MAX : LREAL := 100.0;   // 阀位上限 [%] / Valve ceiling
    DL_GCS_T_CAUST   : TIME := T#900S;   // 苛化相超时 [s] / Causticising timeout
    DL_GCS_T_SETTLE  : TIME := T#1800S;  // 澄清相超时 [s] / Clarification timeout
    DL_GCS_T_FILTER  : TIME := T#900S;   // 过滤相超时 [s] / Filtration timeout
    DL_GCS_ZERO      : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonCaust(IN := (_ePhase = E_DL_GcsCaustPhase.eGcsCaust) AND (NOT _bFault), PT := DL_GCS_T_CAUST);
tonSettle(IN := (_ePhase = E_DL_GcsCaustPhase.eGcsSettle) AND (NOT _bFault), PT := DL_GCS_T_SETTLE);
tonFilter(IN := (_ePhase = E_DL_GcsCaustPhase.eGcsFilter) AND (NOT _bFault), PT := DL_GCS_T_FILTER);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存与澄清位 + 迁相位 + 清阀位） ---*)
IF NOT _bInit THEN
    _bInit  := TRUE;
    _ePhase := E_DL_GcsCaustPhase.eGcsIdle;
    _uCode  := 9660;
    _bFault := FALSE;
    _bSettL := FALSE;
    _fValve := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_GcsCaustPhase.eGcsIdle;
    _bFault := FALSE;
    _bSettL := FALSE;
    _uCode  := 9660;
    _fValve := 0.0;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fGreenLiquorFlow <> fGreenLiquorFlow) OR ((fGreenLiquorFlow - fGreenLiquorFlow) <> (fGreenLiquorFlow - fGreenLiquorFlow)) THEN _bFin := FALSE; END_IF
IF (fLimeDose <> fLimeDose) OR ((fLimeDose - fLimeDose) <> (fLimeDose - fLimeDose)) THEN _bFin := FALSE; END_IF
IF (fCausticity <> fCausticity) OR ((fCausticity - fCausticity) <> (fCausticity - fCausticity)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：流量与苛化度必须落量程 ---*)
_bDom := TRUE;
IF (fGreenLiquorFlow < DL_GCS_ZERO) OR (fGreenLiquorFlow > DL_GCS_FLOW_MAX) THEN _bDom := FALSE; END_IF
IF (fLimeDose < DL_GCS_ZERO) OR (fLimeDose > DL_GCS_LIME_MAX) THEN _bDom := FALSE; END_IF
IF (fCausticity < DL_GCS_ZERO) OR (fCausticity > DL_GCS_CAUS_RNG) THEN _bDom := FALSE; END_IF

(*--- 段 6｜意图计算：苛化度缺口与过量灰补加阀位（全部算完再裁决，R22） ---*)
_fDeficit := DL_GCS_CAUS_LO - fCausticity;
IF _fDeficit < DL_GCS_ZERO THEN _fDeficit := DL_GCS_ZERO; END_IF
_fValve   := fLimeDose / DL_GCS_LIME_REF * DL_GCS_VALVE_MAX
           + _fDeficit * DL_GCS_TRIM_K;
IF _fValve < DL_GCS_ZERO THEN _fValve := DL_GCS_ZERO; END_IF
IF _fValve > DL_GCS_VALVE_MAX THEN _fValve := DL_GCS_VALVE_MAX; END_IF

(*--- 段 7｜成因复核：五成因各自独立码位（R190） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9661;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9662;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF
IF (fCausticity < DL_GCS_CAUS_MIN) AND (NOT _bFault) THEN
    _uCode  := 9666;                                        // 故障级：苛化度严重不足
    _bFault := TRUE;
END_IF
IF (fCausticity > DL_GCS_CAUS_MAX) AND (NOT _bFault) THEN
    _uCode  := 9667;                                        // 故障级：石灰过量
    _bFault := TRUE;
END_IF
IF (fGreenLiquorFlow < DL_GCS_FLOW_MIN) AND (NOT _bFault) THEN
    _uCode  := 9668;                                        // 故障级：绿液流量过低
    _bFault := TRUE;
END_IF
IF (fLimeDose < DL_GCS_LIME_MIN) AND (NOT _bFault) AND (_ePhase = E_DL_GcsCaustPhase.eGcsCaust) THEN
    _uCode  := 9669;                                        // 故障级：投加中断
    _bFault := TRUE;
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_GcsCaustPhase.eGcsIdle :
        _fValve := DL_GCS_ZERO;
        IF bEnable AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_GcsCaustPhase.eGcsCaust;
        END_IF
    E_DL_GcsCaustPhase.eGcsCaust :
        (* 苛化反应相：按缺口补加石灰乳，苛化度进工艺带才转澄清 *)
        IF fCausticity >= DL_GCS_CAUS_LO THEN
            _ePhase := E_DL_GcsCaustPhase.eGcsSettle;
        END_IF
        IF tonCaust.Q AND (NOT _bFault) AND (fCausticity < DL_GCS_CAUS_LO) THEN
            _uCode  := 9663;                                // 故障级：苛化相超时
            _bFault := TRUE;
        END_IF
    E_DL_GcsCaustPhase.eGcsSettle :
        (* 澄清相：停止补加，驻留让悬浮物沉降，驻留到即置澄清锁存 *)
        _fValve := DL_GCS_ZERO;
        IF tonSettle.Q AND (NOT _bFault) THEN
            _bSettL := TRUE;                                // 澄清锁存置位
            _ePhase := E_DL_GcsCaustPhase.eGcsFilter;
        END_IF
    E_DL_GcsCaustPhase.eGcsFilter :
        (* 过滤相：不再补加，过滤驻留到即完成 *)
        _fValve := DL_GCS_ZERO;
        IF tonFilter.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_GcsCaustPhase.eGcsDone;
        END_IF
        IF tonFilter.Q AND (NOT _bFault) AND (fCausticity > DL_GCS_CAUS_HI) THEN
            _uCode  := 9665;                                // 故障级：过滤相超时（苛化度过高）
            _bFault := TRUE;
        END_IF
    E_DL_GcsCaustPhase.eGcsDone :
        _fValve   := DL_GCS_ZERO;
        _bSettL   := TRUE;
        _bDoneRpt := TRUE;                                  // 内部单拍置位
        _uCode    := 9660;                                  // 信息级：三段完成
        _ePhase   := E_DL_GcsCaustPhase.eGcsIdle;
    E_DL_GcsCaustPhase.eGcsFault :
        _fValve := DL_GCS_ZERO;                             // 故障相停石灰乳
ELSE
    _uCode  := 9671;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_GcsCaustPhase.eGcsFault;
END_CASE

(*--- 段 9｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_GcsCaustPhase.eGcsFault) THEN
    _ePhase := E_DL_GcsCaustPhase.eGcsFault;
END_IF

(*--- 段 10｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fValve <> _fValve) OR ((_fValve - _fValve) <> (_fValve - _fValve)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9670;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    fLimeValveOut := 0.0;                       // 故障安全值：关石灰乳阀 [%]
    bSettleDone   := FALSE;                     // 故障安全值：撤澄清位
    eState        := E_DL_GcsCaustPhase.eGcsFault;
    bFault        := TRUE;
ELSE
    fLimeValveOut := LIMIT(DL_GCS_ZERO, _fValve, DL_GCS_VALVE_MAX);
    bSettleDone   := _bSettL;
    eState        := _ePhase;
    bFault        := FALSE;
END_IF;
END_FUNCTION_BLOCK
