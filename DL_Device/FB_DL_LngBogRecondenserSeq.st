(*==============================================================================
 * 组件名称 (Component)  : FB_DL_LngBogRecondenserSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : BOG 再冷凝器液位 - 压力 - 负荷协调状态机。七相闭环：
 *                         空闲 -> 液位建立 -> 压力协调 -> 负荷升档 -> 稳态运行 ->
 *                         跳车锁存 / 故障。出口 fLiquidValveOut 为液位调节阀百分比，
 *                         bTripLatch 为跳车锁存位。
 *                         工艺背景：再冷凝器靠过冷 LNG 喷淋把 BOG 冷凝，液位过低会使
 *                         喷淋泵抽空、BOG 直接窜入压缩机吸入造成带液；液位过高则喷淋
 *                         空间不足、冷凝量骤降导致罐压上涨被迫放火炬。压力与负荷必须
 *                         协调升档：负荷一次升太多会把液位瞬间拉低，故必须按档分级。
 * 入参表 (Inputs)       : fBogFlow BOG 流量 [Nm3/h] ｜ fCondLevel 再冷凝器液位 [%]
 *                         fCondPress 再冷凝器压力 [kPa] ｜ bEnable 使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : fLiquidValveOut 液位调节阀位 [%] ｜ bTripLatch 跳车锁存 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9260 ~ 9279，本件专属)：
 *                         9260 信息级 稳态运行达成（eBrnRun 相置位）
 *                         9261 故障级 入参非有限（NaN / ±Inf）
 *                         9262 故障级 组态域越界（流量 / 液位 / 压力超量程）
 *                         9263 故障级 液位建立相超时（600 s）
 *                         9264 故障级 压力协调相超时（300 s）
 *                         9265 故障级 负荷升档相超时（600 s）
 *                         9266 故障级 液位低于 20 %（喷淋泵抽空风险）
 *                         9267 故障级 液位高于 85 %（喷淋空间不足）
 *                         9268 故障级 压力高于 25 kPa（罐压失控，放火炬）
 *                         9269 故障级 BOG 流量高于 15000 Nm3/h（超再冷凝能力）
 *                         9270 故障级 出口量非有限
 *                         9271 故障级 非法相枚举
 *                         复位沿作用域：清跳车与故障锁存 + 迁空闲相 + 清阀位给定（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F2 族 13/20
 *============================================================================*)
TYPE E_DL_BrnRecondPhase :
(
    eBrnIdle    := 0,    // 空闲 / Idle
    eBrnLevel   := 1,    // 液位建立 / Level build-up
    eBrnPress   := 2,    // 压力协调 / Pressure coordination
    eBrnStage   := 3,    // 负荷升档 / Load staging
    eBrnRun     := 4,    // 稳态运行 / Steady operation
    eBrnTrip    := 5,    // 跳车锁存 / Trip latched
    eBrnFault   := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_LngBogRecondenserSeq
VAR_INPUT
    fBogFlow   : LREAL;   // BOG 流量 [Nm3/h] / BOG flow [Nm3 per hour]
    fCondLevel : LREAL;   // 再冷凝器液位 [%] / Recondenser level [percent]
    fCondPress : LREAL;   // 再冷凝器压力 [kPa] / Recondenser pressure [kPa]
    bEnable    : BOOL;    // 使能 [-] / Enable
    bReset     : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    fLiquidValveOut : LREAL;           // 液位调节阀位 [%] / Level control valve [percent]
    bTripLatch      : BOOL;            // 跳车锁存 [-]/ Trip latch
    eState          : E_DL_BrnRecondPhase; // 当前相 [-]/ Current phase
    bFault          : BOOL;            // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_BrnRecondPhase := E_DL_BrnRecondPhase.eBrnIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9260;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bTripL   : BOOL := FALSE;      // 跳车锁存位 [-] / Trip latch
    _bRunRpt  : BOOL := FALSE;      // 稳态单拍内部位 [-] / Internal run pulse
    _fValve   : LREAL := 0.0;       // 阀位意图 [%] / Valve command intent [percent]
    _fLvErr   : LREAL := 0.0;       // 液位偏差 [%] / Level deviation [percent]
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonLevel  : TON;                // 液位建立相驻留计时器 / Level dwell timer
    tonPress  : TON;                // 压力协调相驻留计时器 / Pressure dwell timer
    tonStage  : TON;                // 负荷升档相驻留计时器 / Staging dwell timer
END_VAR
VAR CONSTANT
    DL_BRN_LV_SP    : LREAL := 50.0;     // 液位目标 [%] / Level setpoint [percent]
    DL_BRN_LV_LO    : LREAL := 20.0;     // 液位下限 [%] / Level floor [percent]
    DL_BRN_LV_HI    : LREAL := 85.0;     // 液位上限 [%] / Level ceiling [percent]
    DL_BRN_LV_MAX   : LREAL := 100.0;    // 液位量程上限 [%] / Level range ceiling
    DL_BRN_P_HI     : LREAL := 25.0;     // 压力上限 [kPa] / Pressure ceiling [kPa]
    DL_BRN_P_MIN    : LREAL := 5.0;      // 压力量程下限 [kPa] / Pressure range floor
    DL_BRN_P_MAX    : LREAL := 60.0;     // 压力量程上限 [kPa] / Pressure range ceiling
    DL_BRN_FLOW_MAX : LREAL := 15000.0;  // BOG 流量上限 [Nm3/h] / BOG flow ceiling
    DL_BRN_FLOW_RNG : LREAL := 40000.0;  // BOG 流量量程上限 [Nm3/h] / BOG flow range ceiling
    DL_BRN_VALVE_K  : LREAL := 1.60;     // 液位偏差到阀位增益 [%/1%] / Level to valve gain
    DL_BRN_VALVE_MAX: LREAL := 100.0;    // 阀位上限 [%] / Valve ceiling
    DL_BRN_T_LEVEL  : TIME := T#600S;    // 液位建立相超时 [s] / Level phase timeout
    DL_BRN_T_PRESS  : TIME := T#300S;    // 压力协调相超时 [s] / Pressure phase timeout
    DL_BRN_T_STAGE  : TIME := T#600S;    // 升档相超时 [s] / Staging phase timeout
    DL_BRN_ZERO     : LREAL := 0.0;      // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bRunRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonLevel(IN := (_ePhase = E_DL_BrnRecondPhase.eBrnLevel) AND (NOT _bFault), PT := DL_BRN_T_LEVEL);
tonPress(IN := (_ePhase = E_DL_BrnRecondPhase.eBrnPress) AND (NOT _bFault), PT := DL_BRN_T_PRESS);
tonStage(IN := (_ePhase = E_DL_BrnRecondPhase.eBrnStage) AND (NOT _bFault), PT := DL_BRN_T_STAGE);

(*--- 段 3｜首扫初始化与复位沿（作用域：清双锁存 + 迁相位 + 清阀位） ---*)
IF NOT _bInit THEN
    _bInit  := TRUE;
    _ePhase := E_DL_BrnRecondPhase.eBrnIdle;
    _uCode  := 9260;
    _bFault := FALSE;
    _bTripL := FALSE;
    _fValve := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_BrnRecondPhase.eBrnIdle;
    _bFault := FALSE;
    _bTripL := FALSE;
    _uCode  := 9260;
    _fValve := 0.0;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fBogFlow <> fBogFlow) OR ((fBogFlow - fBogFlow) <> (fBogFlow - fBogFlow)) THEN _bFin := FALSE; END_IF
IF (fCondLevel <> fCondLevel) OR ((fCondLevel - fCondLevel) <> (fCondLevel - fCondLevel)) THEN _bFin := FALSE; END_IF
IF (fCondPress <> fCondPress) OR ((fCondPress - fCondPress) <> (fCondPress - fCondPress)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：流量、液位、压力必须落量程 ---*)
_bDom := TRUE;
IF (fBogFlow < DL_BRN_ZERO) OR (fBogFlow > DL_BRN_FLOW_RNG) THEN _bDom := FALSE; END_IF
IF (fCondLevel < DL_BRN_ZERO) OR (fCondLevel > DL_BRN_LV_MAX) THEN _bDom := FALSE; END_IF
IF (fCondPress < DL_BRN_P_MIN) OR (fCondPress > DL_BRN_P_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜意图计算：液位偏差与阀位（全部算完再裁决，R22） ---*)
_fLvErr := DL_BRN_LV_SP - fCondLevel;
_fValve := _fLvErr * DL_BRN_VALVE_K;
IF _fValve < DL_BRN_ZERO THEN _fValve := DL_BRN_ZERO; END_IF
IF _fValve > DL_BRN_VALVE_MAX THEN _fValve := DL_BRN_VALVE_MAX; END_IF

(*--- 段 7｜跳车与成因复核：每成因独立码位（R190） ---*)
IF (fCondLevel < DL_BRN_LV_LO) AND (NOT _bFault) THEN
    _bTripL := TRUE;                                        // 跳车锁存置位
    _uCode  := 9266;                                        // 故障级：液位过低
    _bFault := TRUE;
END_IF
IF (fCondLevel > DL_BRN_LV_HI) AND (NOT _bFault) THEN
    _bTripL := TRUE;
    _uCode  := 9267;                                        // 故障级：液位过高
    _bFault := TRUE;
END_IF
IF (fCondPress > DL_BRN_P_HI) AND (NOT _bFault) THEN
    _bTripL := TRUE;
    _uCode  := 9268;                                        // 故障级：压力失控
    _bFault := TRUE;
END_IF
IF (fBogFlow > DL_BRN_FLOW_MAX) AND (NOT _bFault) THEN
    _bTripL := TRUE;
    _uCode  := 9269;                                        // 故障级：超再冷凝能力
    _bFault := TRUE;
END_IF
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9261;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9262;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_BrnRecondPhase.eBrnIdle :
        _fValve := DL_BRN_ZERO;
        IF bEnable AND (NOT _bFault) AND (NOT _bTripL) AND _bFin AND _bDom THEN
            _ePhase := E_DL_BrnRecondPhase.eBrnLevel;
        END_IF
    E_DL_BrnRecondPhase.eBrnLevel :
        (* 液位建立相：先把液位拉到目标带，未达带前不做压力协调 *)
        IF fCondLevel >= DL_BRN_LV_LO THEN
            _ePhase := E_DL_BrnRecondPhase.eBrnPress;
        END_IF
        IF tonLevel.Q AND (NOT _bFault) THEN
            _uCode  := 9263;                                // 故障级：液位建立超时
            _bFault := TRUE;
        END_IF
    E_DL_BrnRecondPhase.eBrnPress :
        (* 压力协调相：压力进带上限以内才允许抬负荷 *)
        IF fCondPress <= DL_BRN_P_HI THEN
            _ePhase := E_DL_BrnRecondPhase.eBrnStage;
        END_IF
        IF tonPress.Q AND (NOT _bFault) THEN
            _uCode  := 9264;                                // 故障级：压力协调超时
            _bFault := TRUE;
        END_IF
    E_DL_BrnRecondPhase.eBrnStage :
        (* 负荷升档相：按 BOG 流量分级投用，分级驻留防液位骤降 *)
        IF (fCondLevel >= DL_BRN_LV_LO) AND (fCondLevel <= DL_BRN_LV_HI) THEN
            _ePhase := E_DL_BrnRecondPhase.eBrnRun;
        END_IF
        IF tonStage.Q AND (NOT _bFault) THEN
            _uCode  := 9265;                                // 故障级：升档相超时
            _bFault := TRUE;
        END_IF
    E_DL_BrnRecondPhase.eBrnRun :
        (* 稳态相：液位闭环，液位或压力出带即回压力协调相重排 *)
        _bRunRpt := TRUE;                                   // 单拍内部置位（信息级）
        _uCode   := 9260;                                   // 信息级：稳态运行
        IF (fCondLevel < DL_BRN_LV_LO) OR (fCondPress > DL_BRN_P_HI) THEN
            _ePhase := E_DL_BrnRecondPhase.eBrnPress;
        END_IF
        IF NOT bEnable THEN
            _ePhase := E_DL_BrnRecondPhase.eBrnIdle;
        END_IF
    E_DL_BrnRecondPhase.eBrnTrip :
        _fValve := DL_BRN_ZERO;                             // 跳车相阀位归零
    E_DL_BrnRecondPhase.eBrnFault :
        _fValve := DL_BRN_ZERO;                             // 故障相阀位归零
ELSE
    _uCode  := 9271;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_BrnRecondPhase.eBrnFault;
END_CASE

(*--- 段 9｜跳车与故障迁相闸（置于解除段之后，R258） ---*)
IF _bTripL AND (NOT _bFault) AND (_ePhase <> E_DL_BrnRecondPhase.eBrnTrip) THEN
    _ePhase := E_DL_BrnRecondPhase.eBrnTrip;
END_IF
IF _bFault AND (_ePhase <> E_DL_BrnRecondPhase.eBrnFault) THEN
    _ePhase := E_DL_BrnRecondPhase.eBrnFault;
END_IF

(*--- 段 10｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fValve <> _fValve) OR ((_fValve - _fValve) <> (_fValve - _fValve)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9270;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    fLiquidValveOut := 0.0;                       // 故障安全值：关液位阀，防带液 [%]
    bTripLatch      := _bTripL;                   // 跳车事实锁存对外回放
    eState          := E_DL_BrnRecondPhase.eBrnFault;
    bFault          := TRUE;
ELSE
    fLiquidValveOut := LIMIT(DL_BRN_ZERO, _fValve, DL_BRN_VALVE_MAX);
    bTripLatch      := _bTripL;
    eState          := _ePhase;
    bFault          := FALSE;
END_IF;
END_FUNCTION_BLOCK
