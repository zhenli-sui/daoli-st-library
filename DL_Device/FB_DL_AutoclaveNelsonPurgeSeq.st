(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AutoclaveNelsonPurgeSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 灭菌釜空气排除（Nelson 曲线判据）与升温许可时序。五相闭环：
 *                         空闲 -> 排空供汽 -> Nelson 判据确认 -> 升温许可 -> 故障。
 *                         Nelson 判据：在某一腔压下，腔温与对应饱和温度之差 <= 1.0 K 即
 *                         认为腔内空气已排尽（纯蒸汽充满）。出口 bAirRemoved 即该判据的
 *                         锁存结果，fSteamValveOut 为进汽阀位。
 *                         工艺背景：腔内残留空气会形成气袋，气袋内分压使局部温度远低于
 *                         饱和温度，是灭菌不合格（生物指示剂阳性）最主要的原因，也是
 *                         EN285 强制验证项，故必须在升温许可之前单独成相判定。
 * 入参表 (Inputs)       : fChamberTemp 腔温 [degC] ｜ fChamberPress 腔压 [bar]
 *                         fDrainTemp 疏水温度 [degC] ｜ bStart 启动 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : bAirRemoved 空气已排尽 [-]/ ｜ fSteamValveOut 进汽阀位 [%]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9540 ~ 9549，本件专属)：
 *                         9540 信息级 空气排尽、升温许可给出（eAnpReady 相置位）
 *                         9541 故障级 入参非有限（NaN / ±Inf）
 *                         9542 故障级 组态域越界（温度 / 压力超量程）
 *                         9543 故障级 排空供汽相超时（600 s）
 *                         9544 故障级 Nelson 判据确认相超时（900 s）
 *                         9545 故障级 腔温低于 100 degC（不足以建立饱和）
 *                         9546 故障级 疏水温度与腔温偏差超限（疏水阀故障）
 *                         9547 故障级 腔压低于 1.2 bar（无法建立正压排空）
 *                         9548 故障级 出口量非有限
 *                         9549 故障级 非法相枚举
 *                         复位沿作用域：清排尽锁存 + 迁空闲相 + 清进汽阀位（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F3 族 27/30
 *============================================================================*)
TYPE E_DL_AnpPurgePhase :
(
    eAnpIdle   := 0,    // 空闲 / Idle
    eAnpPurge  := 1,    // 排空供汽 / Purge steam admission
    eAnpNelson := 2,    // Nelson 判据确认 / Nelson criterion confirmation
    eAnpReady  := 3,    // 升温许可 / Heat-up permit
    eAnpFault  := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_AutoclaveNelsonPurgeSeq
VAR_INPUT
    fChamberTemp  : LREAL;   // 腔温 [degC] / Chamber temperature [degC]
    fChamberPress : LREAL;   // 腔压 [bar] / Chamber pressure [bar]
    fDrainTemp    : LREAL;   // 疏水温度 [degC] / Condensate drain temperature [degC]
    bStart        : BOOL;    // 启动命令 [-] / Start command
    bReset        : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    bAirRemoved   : BOOL;             // 空气已排尽 [-]/ Air removal confirmed
    fSteamValveOut: LREAL;            // 进汽阀位给定 [%] / Steam valve command [percent]
    eState        : E_DL_AnpPurgePhase; // 当前相 [-]/ Current phase
    bFault        : BOOL;             // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_AnpPurgePhase := E_DL_AnpPurgePhase.eAnpIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9540;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bRemoved : BOOL := FALSE;      // 空气排尽锁存位 [-] / Air removal latch
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _fValve   : LREAL := 0.0;       // 阀位意图 [%] / Valve command intent [percent]
    _fTsat    : LREAL := 0.0;       // 对应饱和温度 [degC] / Saturation temperature [degC]
    _fDelta   : LREAL := 0.0;       // 温度与饱和温度差 [K] / Temperature approach [K]
    _fDrainDev: LREAL := 0.0;       // 疏水与腔温偏差 [K] / Drain to chamber deviation [K]
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonPurge  : TON;                // 排空供汽相驻留计时器 / Purge phase dwell timer
    tonNelson : TON;                // Nelson 确认相驻留计时器 / Nelson dwell timer
END_VAR
VAR CONSTANT
    DL_ANP_TSAT_0  : LREAL := 100.0;   // 饱和温度基点 [degC] / Saturation base temperature
    DL_ANP_TSAT_K  : LREAL := 16.75;   // 饱和温升系数 [degC/bar] / Saturation gain
    DL_ANP_P_REF   : LREAL := 1.0;     // 压力基点 [bar] / Pressure reference
    DL_ANP_DELTA_L : LREAL := 1.0;     // Nelson 判据温差限 [K] / Nelson approach limit [K]
    DL_ANP_P_MIN   : LREAL := 1.2;     // 正压排空下限 [bar] / Purge pressure floor
    DL_ANP_P_MAX   : LREAL := 4.5;     // 压力量程上限 [bar] / Pressure range ceiling
    DL_ANP_T_MIN   : LREAL := 20.0;    // 腔温量程下限 [degC] / Chamber temperature floor
    DL_ANP_T_MAX   : LREAL := 145.0;   // 腔温量程上限 [degC] / Chamber temperature ceiling
    DL_ANP_T_SATMIN: LREAL := 100.0;   // 有效饱和温度下限 [degC] / Saturation temperature floor
    DL_ANP_DRAIN_DEV: LREAL := 15.0;   // 疏水偏差限 [K] / Drain deviation limit [K]
    DL_ANP_VALVE_P : LREAL := 60.0;    // 排空相阀位给定 [%] / Purge valve command
    DL_ANP_VALVE_H : LREAL := 100.0;   // 升温相阀位给定 [%] / Heat-up valve command
    DL_ANP_VALVE_MAX: LREAL := 100.0;  // 阀位上限 [%] / Valve ceiling
    DL_ANP_T_PURGE : TIME := T#600S;   // 排空相超时 [s] / Purge phase timeout
    DL_ANP_T_NELSON: TIME := T#900S;   // Nelson 相超时 [s] / Nelson phase timeout
    DL_ANP_ZERO    : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（本件无需单拍位，保留段位以统一口径） ---*)
_fDelta := DL_ANP_ZERO;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonPurge(IN := (_ePhase = E_DL_AnpPurgePhase.eAnpPurge) AND (NOT _bFault), PT := DL_ANP_T_PURGE);
tonNelson(IN := (_ePhase = E_DL_AnpPurgePhase.eAnpNelson) AND (NOT _bFault), PT := DL_ANP_T_NELSON);

(*--- 段 3｜首扫初始化与复位沿（作用域：清双锁存 + 迁相位 + 清阀位） ---*)
IF NOT _bInit THEN
    _bInit    := TRUE;
    _ePhase   := E_DL_AnpPurgePhase.eAnpIdle;
    _uCode    := 9540;
    _bFault   := FALSE;
    _bRemoved := FALSE;
    _fValve   := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase   := E_DL_AnpPurgePhase.eAnpIdle;
    _bFault   := FALSE;
    _bRemoved := FALSE;
    _uCode    := 9540;
    _fValve   := 0.0;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fChamberTemp <> fChamberTemp) OR ((fChamberTemp - fChamberTemp) <> (fChamberTemp - fChamberTemp)) THEN _bFin := FALSE; END_IF
IF (fChamberPress <> fChamberPress) OR ((fChamberPress - fChamberPress) <> (fChamberPress - fChamberPress)) THEN _bFin := FALSE; END_IF
IF (fDrainTemp <> fDrainTemp) OR ((fDrainTemp - fDrainTemp) <> (fDrainTemp - fDrainTemp)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：温度与压力必须落量程 ---*)
_bDom := TRUE;
IF (fChamberTemp < DL_ANP_T_MIN) OR (fChamberTemp > DL_ANP_T_MAX) THEN _bDom := FALSE; END_IF
IF (fChamberPress < DL_ANP_P_REF) OR (fChamberPress > DL_ANP_P_MAX) THEN _bDom := FALSE; END_IF
IF (fDrainTemp < DL_ANP_T_MIN) OR (fDrainTemp > DL_ANP_T_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜意图计算：Nelson 判据量（饱和温度、温差、疏水偏差） ---*)
_fTsat     := DL_ANP_TSAT_0 + DL_ANP_TSAT_K * (fChamberPress - DL_ANP_P_REF);
_fDelta    := fChamberTemp - _fTsat;
_fDrainDev := ABS(fDrainTemp - fChamberTemp);

(*--- 段 7｜成因复核：每条成因独立码位并分别置位（R190） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9541;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9542;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF
IF (fChamberTemp < DL_ANP_T_SATMIN) AND (NOT _bFault) THEN
    _uCode  := 9545;                                        // 故障级：腔温不足
    _bFault := TRUE;
END_IF
IF (fChamberPress < DL_ANP_P_MIN) AND (NOT _bFault) THEN
    _uCode  := 9547;                                        // 故障级：无法建立正压排空
    _bFault := TRUE;
END_IF
IF (_fDrainDev > DL_ANP_DRAIN_DEV) AND (NOT _bFault) THEN
    _uCode  := 9546;                                        // 故障级：疏水偏差超限
    _bFault := TRUE;
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_AnpPurgePhase.eAnpIdle :
        _fValve := DL_ANP_ZERO;
        IF bStart AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_AnpPurgePhase.eAnpPurge;
        END_IF
    E_DL_AnpPurgePhase.eAnpPurge :
        (* 排空供汽相：定阀位供汽，腔压达到正压排空下限才转判据确认 *)
        _fValve := DL_ANP_VALVE_P;
        IF fChamberPress >= DL_ANP_P_MIN THEN
            _ePhase := E_DL_AnpPurgePhase.eAnpNelson;
        END_IF
        IF tonPurge.Q AND (NOT _bFault) THEN
            _uCode  := 9543;                                // 故障级：排空相超时
            _bFault := TRUE;
        END_IF
    E_DL_AnpPurgePhase.eAnpNelson :
        (* Nelson 确认相：温差进入 1.0 K 内即判空气排尽并锁存 *)
        _fValve := DL_ANP_VALVE_P;
        IF _fDelta <= DL_ANP_DELTA_L THEN
            _bRemoved := TRUE;                              // 排尽事实锁存
            _ePhase   := E_DL_AnpPurgePhase.eAnpReady;
        END_IF
        IF tonNelson.Q AND (NOT _bFault) AND (NOT _bRemoved) THEN
            _uCode  := 9544;                                // 故障级：判据确认超时
            _bFault := TRUE;
        END_IF
    E_DL_AnpPurgePhase.eAnpReady :
        (* 升温许可相：进汽阀全开，排尽锁存保持对外 *)
        _fValve := DL_ANP_VALVE_H;
        _uCode  := 9540;                                    // 信息级：排尽并给出升温许可
        IF NOT bStart THEN
            _ePhase := E_DL_AnpPurgePhase.eAnpIdle;
        END_IF
    E_DL_AnpPurgePhase.eAnpFault :
        _fValve := DL_ANP_ZERO;                             // 故障相全关进汽阀
ELSE
    _uCode  := 9549;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_AnpPurgePhase.eAnpFault;
END_CASE

(*--- 段 9｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_AnpPurgePhase.eAnpFault) THEN
    _ePhase := E_DL_AnpPurgePhase.eAnpFault;
END_IF

(*--- 段 10｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fValve <> _fValve) OR ((_fValve - _fValve) <> (_fValve - _fValve)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9548;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    bAirRemoved    := FALSE;                     // 故障安全值：不给升温许可
    fSteamValveOut := 0.0;                      // 故障安全值：关进汽阀 [%]
    eState         := E_DL_AnpPurgePhase.eAnpFault;
    bFault         := TRUE;
ELSE
    bAirRemoved    := _bRemoved AND (_ePhase = E_DL_AnpPurgePhase.eAnpReady);
    fSteamValveOut := LIMIT(DL_ANP_ZERO, _fValve, DL_ANP_VALVE_MAX);
    eState         := _ePhase;
    bFault         := FALSE;
END_IF;
END_FUNCTION_BLOCK
