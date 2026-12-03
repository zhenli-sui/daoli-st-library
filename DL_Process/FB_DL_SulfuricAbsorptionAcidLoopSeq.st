(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SulfuricAbsorptionAcidLoopSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 吸收塔循环酸浓度调节与串酸切换时序。七相闭环：
 *                         空闲 -> 检查 -> 补浓酸 -> 循环均化 -> 串酸切换 -> 完成 / 故障。
 *                         补水阀给定按「目标 98 % 与实测浓度之差 x 增益」给出，浓酸不足时
 *                         阀位为正（加浓酸），过高时阀位为负部分由循环稀释吸收（本件阀位
 *                         只输出正向，负向由工艺稀释水阀独立承担，头注已声明）。
 *                         工艺背景：吸收塔循环酸浓度落在 98 % 附近吸 SO3 效率最高；浓度
 *                         低于 92 % 会导致吸收率骤降并腐蚀碳钢塔壁，高于 99 % 则黏度上升、
 *                         循环泵电流超限，故必须先检查再补水，补水后必须循环均化才能串酸，
 *                         否则会把分层酸直接送进成品罐。
 * 入参表 (Inputs)       : fAcidStrength 循环酸质量分数 [%] 典型 96.5
 *                         fAcidTemp     循环酸温度 [degC] 典型 35.0
 *                         fAcidFlow     循环酸流量 [m3/h] 典型 120.0
 *                         bEnable       时序使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : fMakeupValveOut 补浓酸阀位 [%] ｜ eState 当前相 [-]
 *                         bDone 完成脉冲（单拍）[-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9060 ~ 9079，本件专属)：
 *                         9060 信息级 时序完成（eDone 相置位）
 *                         9061 故障级 入参非有限（NaN / ±Inf）
 *                         9062 故障级 组态域越界（浓度 / 温度 / 流量超量程）
 *                         9063 故障级 检查相超时（30 s 内未就绪）
 *                         9064 故障级 补浓酸相超时（600 s 未达带内）
 *                         9066 故障级 串酸切换相超时（30 s 未完成）
 *                         9067 故障级 出口量非有限
 *                         9068 故障级 入口浓度低于 92 %（腐蚀风险）
 *                         9069 故障级 入口温度高于 45 degC（吸收率劣化）
 *                         复位沿作用域：清故障锁存 + 迁回空闲相 + 清相计时（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F1 族 3/10
 *============================================================================*)
TYPE E_DL_SacLoopPhase :
(
    eSacIdle      := 0,    // 空闲等待使能 / Idle waiting for enable
    eSacCheck     := 1,    // 入口条件检查 / Inlet condition check
    eSacMakeup    := 2,    // 补浓酸并均化 / Concentrated acid makeup
    eSacCirculate := 3,    // 循环均化 / Circulation homogenisation
    eSacSwitch    := 4,    // 串酸切换 / Acid transfer switchover
    eSacDone      := 5,    // 完成单拍 / Completed pulse phase
    eSacFault     := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_SulfuricAbsorptionAcidLoopSeq
VAR_INPUT
    fAcidStrength : LREAL;   // 循环酸质量分数 [%] / Circulating acid mass fraction [percent]
    fAcidTemp     : LREAL;   // 循环酸温度 [degC] / Circulating acid temperature [degC]
    fAcidFlow     : LREAL;   // 循环酸流量 [m3/h] / Circulating acid flow [m3 per hour]
    bEnable       : BOOL;    // 时序使能 [-] / Sequence enable
    bReset        : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    fMakeupValveOut : LREAL;            // 补浓酸阀位给定 [%] / Concentrated acid makeup valve [percent]
    eState          : E_DL_SacLoopPhase; // 当前相 [-]/ Current phase
    bDone           : BOOL;             // 完成脉冲（单拍）[-] / Completion pulse
    bFault          : BOOL;             // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase    : E_DL_SacLoopPhase := E_DL_SacLoopPhase.eSacIdle; // 内部相 [-]/ Internal phase
    _uCode     : UDINT := 9060;      // 信息级码位锁存 [-] / Latched code
    _bFault    : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bDoneRpt  : BOOL := FALSE;      // 完成单拍内部位 [-] / Internal done pulse
    _bInit     : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev  : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge  : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _fValve    : LREAL := 0.0;       // 阀位意图 [%] / Valve command intent [percent]
    _fErrConc  : LREAL := 0.0;       // 浓度偏差 [%] / Concentration deviation [percent]
    _bFin      : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom      : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut      : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonCheck   : TON;                // 检查相驻留计时器 / Check phase dwell timer
    tonMakeup  : TON;                // 补酸相驻留计时器 / Makeup phase dwell timer
    tonCirc    : TON;                // 循环相驻留计时器 / Circulation phase dwell timer
    tonSwitch  : TON;                // 切换相驻留计时器 / Switchover phase dwell timer
END_VAR
VAR CONSTANT
    DL_SAC_CONC_SP   : LREAL := 98.0;   // 目标浓度 [%] / Target concentration [percent]
    DL_SAC_CONC_BAND : LREAL := 0.3;    // 浓度到达带宽 [%] / Concentration band [percent]
    DL_SAC_CONC_MIN  : LREAL := 92.0;   // 浓度下限（腐蚀红线）[%] / Concentration floor
    DL_SAC_CONC_MAX  : LREAL := 99.0;   // 浓度上限（黏度红线）[%] / Concentration ceiling
    DL_SAC_T_MAX     : LREAL := 45.0;   // 温度上限 [degC] / Temperature ceiling
    DL_SAC_T_MIN     : LREAL := 5.0;    // 温度下限 [degC] / Temperature floor
    DL_SAC_FLOW_MIN  : LREAL := 20.0;   // 循环流量下限 [m3/h] / Circulation flow floor
    DL_SAC_FLOW_MAX  : LREAL := 600.0;  // 循环流量上限 [m3/h] / Circulation flow ceiling
    DL_SAC_VALVE_K   : LREAL := 12.0;   // 浓度偏差到阀位增益 [%/1%] / Deviation to valve gain
    DL_SAC_VALVE_MAX : LREAL := 100.0;  // 阀位上限 [%] / Valve ceiling
    DL_SAC_T_CHECK   : TIME := T#30S;   // 检查相超时 [s] / Check phase timeout
    DL_SAC_T_MAKEUP  : TIME := T#600S;  // 补酸相超时 [s] / Makeup phase timeout
    DL_SAC_T_CIRC    : TIME := T#60S;   // 循环相驻留 [s] / Circulation dwell
    DL_SAC_T_SWITCH  : TIME := T#30S;   // 切换相驻留 [s] / Switchover dwell
    DL_SAC_ZERO      : LREAL := 0.0;    // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonCheck(IN := (_ePhase = E_DL_SacLoopPhase.eSacCheck) AND (NOT _bFault), PT := DL_SAC_T_CHECK);
tonMakeup(IN := (_ePhase = E_DL_SacLoopPhase.eSacMakeup) AND (NOT _bFault), PT := DL_SAC_T_MAKEUP);
tonCirc(IN := (_ePhase = E_DL_SacLoopPhase.eSacCirculate) AND (NOT _bFault), PT := DL_SAC_T_CIRC);
tonSwitch(IN := (_ePhase = E_DL_SacLoopPhase.eSacSwitch) AND (NOT _bFault), PT := DL_SAC_T_SWITCH);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存 + 迁相位 + 清累计量，三域同清） ---*)
IF NOT _bInit THEN
    _bInit   := TRUE;
    _ePhase  := E_DL_SacLoopPhase.eSacIdle;
    _uCode   := 9060;
    _bFault  := FALSE;
    _fValve  := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;                                        // 上拍快照本拍末更新
IF _bRstEdge THEN
    _ePhase := E_DL_SacLoopPhase.eSacIdle;                  // 作用域一：迁回空闲相
    _bFault := FALSE;                                       // 作用域二：清故障锁存
    _uCode  := 9060;                                        // 作用域三：清码位锁存
    _fValve := 0.0;                                         // 作用域三：清给定累计量
END_IF

(*--- 段 4｜入参非有限闸：三路模拟量逐项双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fAcidStrength <> fAcidStrength) OR ((fAcidStrength - fAcidStrength) <> (fAcidStrength - fAcidStrength)) THEN _bFin := FALSE; END_IF
IF (fAcidTemp <> fAcidTemp) OR ((fAcidTemp - fAcidTemp) <> (fAcidTemp - fAcidTemp)) THEN _bFin := FALSE; END_IF
IF (fAcidFlow <> fAcidFlow) OR ((fAcidFlow - fAcidFlow) <> (fAcidFlow - fAcidFlow)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：浓度、温度、流量必须落量程 ---*)
_bDom := TRUE;
IF (fAcidStrength < DL_SAC_CONC_MIN) OR (fAcidStrength > DL_SAC_CONC_MAX) THEN _bDom := FALSE; END_IF
IF (fAcidTemp < DL_SAC_T_MIN) OR (fAcidTemp > DL_SAC_T_MAX) THEN _bDom := FALSE; END_IF
IF (fAcidFlow < DL_SAC_FLOW_MIN) OR (fAcidFlow > DL_SAC_FLOW_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜闸位复核：不可信即锁存故障（码位与 bFault 成对，R101） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9061;                                        // 故障级：入参非有限
    _bFault := TRUE;                                        // R45 配对置位
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9062;                                        // 故障级：组态域越界
    _bFault := TRUE;                                        // R45 配对置位
END_IF

(*--- 段 7｜状态机主体（意图量在 CASE 内只写内部量，出口由段 9 统一映射） ---*)
CASE _ePhase OF
    E_DL_SacLoopPhase.eSacIdle :
        (* 空闲相：阀位归零，使能且无故障才进检查相 *)
        _fValve := DL_SAC_ZERO;
        IF bEnable AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_SacLoopPhase.eSacCheck;
        END_IF
    E_DL_SacLoopPhase.eSacCheck :
        (* 检查相：三路入口条件逐项复核，任一不满足立即锁存对应码位 *)
        _fValve := DL_SAC_ZERO;
        IF fAcidStrength < DL_SAC_CONC_MIN THEN
            _uCode  := 9068;                                // 故障级：浓度低于腐蚀红线
            _bFault := TRUE;                                // R45 配对置位
        ELSE
            IF fAcidTemp > DL_SAC_T_MAX THEN
                _uCode  := 9069;                            // 故障级：温度高于吸收上限
                _bFault := TRUE;                            // R45 配对置位
            ELSE
                _ePhase := E_DL_SacLoopPhase.eSacMakeup;
            END_IF
        END_IF
        IF tonCheck.Q AND (NOT _bFault) THEN
            _uCode  := 9063;                                // 故障级：检查相超时
            _bFault := TRUE;                                // R45 配对置位
        END_IF
    E_DL_SacLoopPhase.eSacMakeup :
        (* 补浓酸相：阀位按浓度偏差比例给出，进入带宽即转循环均化 *)
        _fErrConc := DL_SAC_CONC_SP - fAcidStrength;
        _fValve   := DL_SAC_VALVE_K * _fErrConc;
        IF _fValve < DL_SAC_ZERO THEN _fValve := DL_SAC_ZERO; END_IF
        IF _fValve > DL_SAC_VALVE_MAX THEN _fValve := DL_SAC_VALVE_MAX; END_IF
        IF ABS(_fErrConc) <= DL_SAC_CONC_BAND THEN
            _ePhase := E_DL_SacLoopPhase.eSacCirculate;
        END_IF
        IF tonMakeup.Q AND (NOT _bFault) THEN
            _uCode  := 9064;                                // 故障级：补酸相超时
            _bFault := TRUE;                                // R45 配对置位
        END_IF
    E_DL_SacLoopPhase.eSacCirculate :
        (* 循环均化相：阀位归零，驻留到计时器到时再切串酸 *)
        _fValve := DL_SAC_ZERO;
        IF tonCirc.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_SacLoopPhase.eSacSwitch;
        END_IF
    E_DL_SacLoopPhase.eSacSwitch :
        (* 串酸切换相：阀位保持零，切换动作由外部阀门时序件执行 *)
        _fValve := DL_SAC_ZERO;
        IF tonSwitch.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_SacLoopPhase.eSacDone;
        END_IF
        IF tonSwitch.Q AND _bFault THEN
            _uCode := 9066;                                 // 故障级：切换相超时
        END_IF
    E_DL_SacLoopPhase.eSacDone :
        (* 完成相：置内部单拍位后立即回空闲，出口由段 9 映射为对外脉冲 *)
        _fValve   := DL_SAC_ZERO;
        _bDoneRpt := TRUE;
        _uCode    := 9060;                                  // 信息级：时序完成
        _ePhase   := E_DL_SacLoopPhase.eSacIdle;
    E_DL_SacLoopPhase.eSacFault :
        (* 故障安全相：阀位强制归零，等待复位沿 *)
        _fValve := DL_SAC_ZERO;
ELSE
    (* 非法枚举拦截：锁存故障并迁故障相，不留静默死路 *)
    _uCode  := 9067;                                        // 故障级：非法相 / 出口非有限
    _bFault := TRUE;                                        // R45 配对置位
    _ePhase := E_DL_SacLoopPhase.eSacFault;
END_CASE

(*--- 段 8｜故障迁相闸（置于解除段之后，保证复位沿本拍不被重锁，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_SacLoopPhase.eSacFault) THEN
    _ePhase := E_DL_SacLoopPhase.eSacFault;
END_IF

(*--- 段 9｜出口统一裁决：故障分支全部出口改写安全值，唯一出口赋值段（R19/R23） ---*)
_bOut := TRUE;
IF (_fValve <> _fValve) OR ((_fValve - _fValve) <> (_fValve - _fValve)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9067;                                        // 故障级：出口量非有限
    _bFault := TRUE;                                        // R45 配对置位
END_IF
IF _bFault THEN
    fMakeupValveOut := 0.0;                                 // 故障安全值：关补酸阀 [%]
    eState          := E_DL_SacLoopPhase.eSacFault;         // 故障安全相
    bDone           := FALSE;                               // 故障安全值：完成脉冲置 FALSE
    bFault          := TRUE;                                // 故障锁存对外
ELSE
    fMakeupValveOut := LIMIT(DL_SAC_ZERO, _fValve, DL_SAC_VALVE_MAX);   // 阀位限幅下发
    eState          := _ePhase;                             // 相输出与内部相同源
    bDone           := _bDoneRpt;                           // 完成脉冲单拍对外
    bFault          := FALSE;
END_IF;
END_FUNCTION_BLOCK
