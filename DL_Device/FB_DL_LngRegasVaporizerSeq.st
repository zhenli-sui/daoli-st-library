(*==============================================================================
 * 组件名称 (Component)  : FB_DL_LngRegasVaporizerSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 再气化器出口温控与海水/空温列切换。五相闭环：
 *                         空闲 -> 海水列运行 -> 加热阀修正 -> 稳定确认 -> 完成 / 故障。
 *                         出口 fHeatValveOut 为热源（海水泵旁路或浸没燃烧）阀位百分比，
 *                         bSwitchReq 为列切换请求位。海水温度低于 8 degC 时海水列换热能力
 *                         不足，必须请求切到空温/浸没燃烧列，否则出口天然气温度跌破 0 degC
 *                         会使下游管输水合物生成条件成立，形成冰堵。
 * 入参表 (Inputs)       : fOutletTemp 天然气出口温度 [degC] ｜ fSeawaterTemp 海水温度 [degC]
 *                         fGasFlow 天然气流量 [Nm3/h] ｜ bEnable 使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : fHeatValveOut 热源阀位 [%] ｜ bSwitchReq 列切换请求 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9380 ~ 9389，本件专属)：
 *                         9380 信息级 出口温度稳定完成（eLrvDone 相置位）
 *                         9381 故障级 入参非有限（NaN / ±Inf）
 *                         9382 故障级 组态域越界（温度 / 流量超量程）
 *                         9383 故障级 海水列运行相超时（900 s）
 *                         9384 故障级 稳定确认相超时（300 s）
 *                         9385 故障级 出口温度低于 0 degC（水合物风险）
 *                         9386 故障级 海水温度低于 8 degC（换热能力不足）
 *                         9387 故障级 天然气流量低于 500 Nm3/h（低负荷）
 *                         9388 故障级 出口量非有限
 *                         9389 故障级 非法相枚举
 *                         复位沿作用域：清锁存 + 迁空闲相 + 清阀位与切换请求（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F2 族 19/20
 *============================================================================*)
TYPE E_DL_LrvRegasPhase :
(
    eLrvIdle     := 0,    // 空闲 / Idle
    eLrvSeawater := 1,    // 海水列运行 / Seawater train in service
    eLrvTrim     := 2,    // 加热阀修正 / Heat valve trim
    eLrvStable   := 3,    // 稳定确认 / Stabilisation confirmation
    eLrvDone     := 4,    // 完成单拍 / Completed pulse phase
    eLrvFault    := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_LngRegasVaporizerSeq
VAR_INPUT
    fOutletTemp  : LREAL;   // 天然气出口温度 [degC] / Gas outlet temperature [degC]
    fSeawaterTemp: LREAL;   // 海水温度 [degC] / Seawater temperature [degC]
    fGasFlow     : LREAL;   // 天然气流量 [Nm3/h] / Gas flow [Nm3 per hour]
    bEnable      : BOOL;    // 使能 [-] / Enable
    bReset       : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    fHeatValveOut : LREAL;             // 热源阀位给定 [%] / Heat source valve command [percent]
    bSwitchReq    : BOOL;              // 列切换请求 [-]/ Train switchover request
    eState        : E_DL_LrvRegasPhase; // 当前相 [-]/ Current phase
    bFault        : BOOL;              // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_LrvRegasPhase := E_DL_LrvRegasPhase.eLrvIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9380;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bDoneRpt : BOOL := FALSE;      // 完成单拍内部位 [-] / Internal done pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _fValve   : LREAL := 0.0;       // 阀位意图 [%] / Valve command intent [percent]
    _fErr     : LREAL := 0.0;       // 温度偏差 [K] / Temperature deviation [K]
    _bSwitch  : BOOL := FALSE;      // 切换请求意图 [-] / Switch request intent
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonRun    : TON;                // 海水列运行相驻留计时器 / Seawater dwell timer
    tonStable : TON;                // 稳定相驻留计时器 / Stabilisation dwell timer
END_VAR
VAR CONSTANT
    DL_LRV_T_SP      : LREAL := 5.0;     // 出口温度目标 [degC] / Outlet temperature setpoint
    DL_LRV_T_BAND    : LREAL := 1.0;     // 温度到达带宽 [K] / Temperature band [K]
    DL_LRV_T_FLOOR   : LREAL := 0.0;     // 出口温度跳车线 [degC] / Outlet temperature trip line
    DL_LRV_T_MIN     : LREAL := -30.0;   // 出口温度量程下限 [degC] / Outlet temperature floor
    DL_LRV_T_MAX     : LREAL := 40.0;    // 出口温度量程上限 [degC] / Outlet temperature ceiling
    DL_LRV_SW_FLOOR  : LREAL := 8.0;     // 海水切换温度 [degC] / Seawater switchover temperature
    DL_LRV_SW_MIN    : LREAL := -5.0;    // 海水量程下限 [degC] / Seawater range floor
    DL_LRV_SW_MAX    : LREAL := 40.0;    // 海水量程上限 [degC] / Seawater range ceiling
    DL_LRV_FLOW_MIN  : LREAL := 500.0;   // 天然气流量下限 [Nm3/h] / Gas flow floor
    DL_LRV_FLOW_MAX  : LREAL := 200000.0;// 天然气流量上限 [Nm3/h] / Gas flow ceiling
    DL_LRV_VALVE_K   : LREAL := 8.0;     // 温度偏差到阀位增益 [%/K] / Deviation to valve gain
    DL_LRV_VALVE_MAX : LREAL := 100.0;   // 阀位上限 [%] / Valve ceiling
    DL_LRV_T_RUN     : TIME := T#900S;   // 海水列运行相超时 [s] / Seawater phase timeout
    DL_LRV_T_STABLE  : TIME := T#300S;   // 稳定相驻留 [s] / Stabilisation dwell
    DL_LRV_ZERO      : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonRun(IN := (_ePhase = E_DL_LrvRegasPhase.eLrvSeawater) AND (NOT _bFault), PT := DL_LRV_T_RUN);
tonStable(IN := (_ePhase = E_DL_LrvRegasPhase.eLrvStable) AND (NOT _bFault), PT := DL_LRV_T_STABLE);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存 + 迁相位 + 清给定，三域同清） ---*)
IF NOT _bInit THEN
    _bInit   := TRUE;
    _ePhase  := E_DL_LrvRegasPhase.eLrvIdle;
    _uCode   := 9380;
    _bFault  := FALSE;
    _fValve  := 0.0;
    _bSwitch := FALSE;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase  := E_DL_LrvRegasPhase.eLrvIdle;
    _bFault  := FALSE;
    _uCode   := 9380;
    _fValve  := 0.0;
    _bSwitch := FALSE;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fOutletTemp <> fOutletTemp) OR ((fOutletTemp - fOutletTemp) <> (fOutletTemp - fOutletTemp)) THEN _bFin := FALSE; END_IF
IF (fSeawaterTemp <> fSeawaterTemp) OR ((fSeawaterTemp - fSeawaterTemp) <> (fSeawaterTemp - fSeawaterTemp)) THEN _bFin := FALSE; END_IF
IF (fGasFlow <> fGasFlow) OR ((fGasFlow - fGasFlow) <> (fGasFlow - fGasFlow)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：温度与流量必须落量程 ---*)
_bDom := TRUE;
IF (fOutletTemp < DL_LRV_T_MIN) OR (fOutletTemp > DL_LRV_T_MAX) THEN _bDom := FALSE; END_IF
IF (fSeawaterTemp < DL_LRV_SW_MIN) OR (fSeawaterTemp > DL_LRV_SW_MAX) THEN _bDom := FALSE; END_IF
IF (fGasFlow < DL_LRV_FLOW_MIN) OR (fGasFlow > DL_LRV_FLOW_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜意图计算：温度偏差、阀位与切换请求（全部算完再裁决，R22） ---*)
_fErr    := DL_LRV_T_SP - fOutletTemp;
_fValve  := DL_LRV_VALVE_K * _fErr;
IF _fValve < DL_LRV_ZERO THEN _fValve := DL_LRV_ZERO; END_IF
IF _fValve > DL_LRV_VALVE_MAX THEN _fValve := DL_LRV_VALVE_MAX; END_IF
_bSwitch := fSeawaterTemp < DL_LRV_SW_FLOOR;

(*--- 段 7｜闸位与成因复核（码位与 bFault 成对，R101；成因各自独立码位） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9381;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9382;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF
IF (fOutletTemp < DL_LRV_T_FLOOR) AND (NOT _bFault) THEN
    _uCode  := 9385;                                        // 故障级：水合物风险
    _bFault := TRUE;
END_IF
IF _bSwitch AND (NOT _bFault) THEN
    _uCode  := 9386;                                        // 故障级：海水换热能力不足
    _bFault := TRUE;
END_IF
IF (fGasFlow < DL_LRV_FLOW_MIN) AND (NOT _bFault) THEN
    _uCode  := 9387;                                        // 故障级：低负荷
    _bFault := TRUE;
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_LrvRegasPhase.eLrvIdle :
        _fValve := DL_LRV_ZERO;
        IF bEnable AND (NOT _bFault) AND _bFin AND _bDom AND (NOT _bSwitch) THEN
            _ePhase := E_DL_LrvRegasPhase.eLrvSeawater;
        END_IF
    E_DL_LrvRegasPhase.eLrvSeawater :
        (* 海水列运行相：阀位按偏差给定，进入带宽转修正相 *)
        IF ABS(_fErr) <= DL_LRV_T_BAND THEN
            _ePhase := E_DL_LrvRegasPhase.eLrvTrim;
        END_IF
        IF tonRun.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_LrvRegasPhase.eLrvStable;       // 到时不报故障，转稳定确认
        END_IF
    E_DL_LrvRegasPhase.eLrvTrim :
        (* 修正相：阀位保持偏差比例给定，偏差回带内转稳定 *)
        IF ABS(_fErr) <= DL_LRV_T_BAND THEN
            _ePhase := E_DL_LrvRegasPhase.eLrvStable;
        END_IF
        IF tonRun.Q AND (NOT _bFault) THEN
            _uCode  := 9383;                                // 故障级：运行相超时
            _bFault := TRUE;
        END_IF
    E_DL_LrvRegasPhase.eLrvStable :
        (* 稳定确认相：偏差在带内并驻留到才判完成 *)
        IF tonStable.Q AND (NOT _bFault) AND (ABS(_fErr) <= DL_LRV_T_BAND) THEN
            _ePhase := E_DL_LrvRegasPhase.eLrvDone;
        END_IF
        IF tonStable.Q AND (NOT _bFault) AND (ABS(_fErr) > DL_LRV_T_BAND) THEN
            _uCode  := 9384;                                // 故障级：稳定相超时
            _bFault := TRUE;
        END_IF
    E_DL_LrvRegasPhase.eLrvDone :
        _bDoneRpt := TRUE;                                  // 内部单拍置位
        _uCode    := 9380;                                  // 信息级：出口温度稳定
        _ePhase   := E_DL_LrvRegasPhase.eLrvIdle;
    E_DL_LrvRegasPhase.eLrvFault :
        _fValve := DL_LRV_ZERO;                             // 故障相关热源阀
ELSE
    _uCode  := 9389;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_LrvRegasPhase.eLrvFault;
END_CASE

(*--- 段 9｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_LrvRegasPhase.eLrvFault) THEN
    _ePhase := E_DL_LrvRegasPhase.eLrvFault;
END_IF

(*--- 段 10｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fValve <> _fValve) OR ((_fValve - _fValve) <> (_fValve - _fValve)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9388;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    fHeatValveOut := 0.0;                            // 故障安全值：关热源阀 [%]
    bSwitchReq    := _bSwitch;                       // 切换请求按实测成因对外（信息性）
    eState        := E_DL_LrvRegasPhase.eLrvFault;   // 故障安全相
    bFault        := TRUE;
ELSE
    fHeatValveOut := LIMIT(DL_LRV_ZERO, _fValve, DL_LRV_VALVE_MAX);
    bSwitchReq    := _bSwitch;
    eState        := _ePhase;
    bFault        := FALSE;
END_IF;
END_FUNCTION_BLOCK
