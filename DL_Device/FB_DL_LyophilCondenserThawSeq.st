(*==============================================================================
 * 组件名称 (Component)  : FB_DL_LyophilCondenserThawSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 冷阱化霜 - 排水 - 复抽真空 - 复压时序。六相闭环：
 *                         空闲 -> 化霜 -> 排水 -> 复抽真空 -> 待运行 / 故障。
 *                         出口 fDefrostValveOut 为化霜加热阀百分比，bReadyToRun 为可开
 *                         下一批的放行位。
 *                         工艺背景：冷阱盘管在批间积冰，冰层超过 5 mm 会显著降低捕水能力，
 *                         使一次干燥后期真空度失控。化霜必须彻底（冷阱温度回到 +5 degC
 *                         以上）并排净融水，否则复抽真空气化潜热会把残水重新冻成冰堵，
 *                         出现「越抽越差」的假真空；复抽到 0.5 mbar 以下才允许开下一批。
 * 入参表 (Inputs)       : fCondTemp 冷阱温度 [degC] ｜ fCondPress 冷阱压力 [mbar]
 *                         fDefrostTemp 化霜介质温度 [degC] ｜ bEnable 使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : fDefrostValveOut 化霜加热阀位 [%] ｜ bReadyToRun 可运行放行 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9460 ~ 9479，本件专属)：
 *                         9460 信息级 冷阱待运行（eLctReady 相置位）
 *                         9461 故障级 入参非有限（NaN / ±Inf）
 *                         9462 故障级 组态域越界（冷阱温度 / 压力 / 介质温度超量程）
 *                         9464 故障级 排水相超时（600 s）
 *                         9466 故障级 化霜介质温度低于 20 degC（热量不足）
 *                         9467 故障级 化霜结束时冷阱温度仍低于 5 degC（未彻底）
 *                         9468 故障级 复抽真空未达 0.5 mbar
 *                         9469 故障级 冷阱压力高于 1000 mbar（真空泵失效）
 *                         9470 故障级 出口量非有限
 *                         9471 故障级 非法相枚举
 *                         复位沿作用域：清锁存与放行位 + 迁空闲相 + 清化霜阀位（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F3 族 23/30
 *============================================================================*)
TYPE E_DL_LctThawPhase :
(
    eLctIdle   := 0,    // 空闲 / Idle
    eLctMelt   := 1,    // 化霜 / Defrosting
    eLctDrain  := 2,    // 排水 / Draining
    eLctRevac  := 3,    // 复抽真空 / Re-evacuation
    eLctReady  := 4,    // 待运行 / Ready to run
    eLctFault  := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_LyophilCondenserThawSeq
VAR_INPUT
    fCondTemp    : LREAL;   // 冷阱温度 [degC] / Condenser temperature [degC]
    fCondPress   : LREAL;   // 冷阱压力 [mbar] / Condenser pressure [mbar]
    fDefrostTemp : LREAL;   // 化霜介质温度 [degC] / Defrost medium temperature [degC]
    bEnable      : BOOL;    // 使能 [-] / Enable
    bReset       : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    fDefrostValveOut : LREAL;            // 化霜加热阀位 [%] / Defrost valve command [percent]
    bReadyToRun      : BOOL;             // 可运行放行 [-]/ Ready to run permit
    eState           : E_DL_LctThawPhase; // 当前相 [-]/ Current phase
    bFault           : BOOL;             // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_LctThawPhase := E_DL_LctThawPhase.eLctIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9460;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bReadyL  : BOOL := FALSE;      // 放行锁存位 [-] / Ready latch
    _fValve   : LREAL := 0.0;       // 阀位意图 [%] / Valve command intent [percent]
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonMelt   : TON;                // 化霜相驻留计时器 / Defrost dwell timer
    tonDrain  : TON;                // 排水相驻留计时器 / Drain dwell timer
    tonRevac  : TON;                // 复抽相驻留计时器 / Re-evacuation dwell timer
END_VAR
VAR CONSTANT
    DL_LCT_T_MELT_OK : LREAL := 5.0;      // 化霜到位温度 [degC] / Defrost complete temperature
    DL_LCT_T_MIN     : LREAL := -90.0;    // 冷阱温度量程下限 [degC] / Condenser temperature floor
    DL_LCT_T_MAX     : LREAL := 60.0;     // 冷阱温度量程上限 [degC] / Condenser temperature ceiling
    DL_LCT_P_VAC     : LREAL := 0.5;      // 复抽目标压力 [mbar] / Re-evacuation target [mbar]
    DL_LCT_P_TRIP    : LREAL := 1000.0;   // 真空失效跳车线 [mbar] / Vacuum loss trip line
    DL_LCT_P_MAX     : LREAL := 1100.0;   // 压力量程上限 [mbar] / Pressure range ceiling
    DL_LCT_T_DEF_MIN : LREAL := 20.0;     // 化霜介质温度下限 [degC] / Defrost medium floor
    DL_LCT_T_DEF_MAX : LREAL := 90.0;     // 化霜介质温度上限 [degC] / Defrost medium ceiling
    DL_LCT_VALVE_K   : LREAL := 1.20;     // 介质温度到阀位增益 [%/K] / Medium to valve gain
    DL_LCT_VALVE_MAX : LREAL := 100.0;    // 阀位上限 [%] / Valve ceiling
    DL_LCT_T_MELT    : TIME := T#1800S;   // 化霜相超时 [s] / Defrost phase timeout
    DL_LCT_T_DRAIN   : TIME := T#600S;    // 排水相超时 [s] / Drain phase timeout
    DL_LCT_T_REVAC   : TIME := T#1200S;   // 复抽相超时 [s] / Re-evacuation timeout
    DL_LCT_ZERO      : LREAL := 0.0;      // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（本件放行为锁存量，无需单拍预清） ---*)
_fValve := DL_LCT_ZERO;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonMelt(IN := (_ePhase = E_DL_LctThawPhase.eLctMelt) AND (NOT _bFault), PT := DL_LCT_T_MELT);
tonDrain(IN := (_ePhase = E_DL_LctThawPhase.eLctDrain) AND (NOT _bFault), PT := DL_LCT_T_DRAIN);
tonRevac(IN := (_ePhase = E_DL_LctThawPhase.eLctRevac) AND (NOT _bFault), PT := DL_LCT_T_REVAC);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存与放行位 + 迁相位 + 清阀位） ---*)
IF NOT _bInit THEN
    _bInit   := TRUE;
    _ePhase  := E_DL_LctThawPhase.eLctIdle;
    _uCode   := 9460;
    _bFault  := FALSE;
    _bReadyL := FALSE;
    _fValve  := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase  := E_DL_LctThawPhase.eLctIdle;
    _bFault  := FALSE;
    _bReadyL := FALSE;
    _uCode   := 9460;
    _fValve  := 0.0;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fCondTemp <> fCondTemp) OR ((fCondTemp - fCondTemp) <> (fCondTemp - fCondTemp)) THEN _bFin := FALSE; END_IF
IF (fCondPress <> fCondPress) OR ((fCondPress - fCondPress) <> (fCondPress - fCondPress)) THEN _bFin := FALSE; END_IF
IF (fDefrostTemp <> fDefrostTemp) OR ((fDefrostTemp - fDefrostTemp) <> (fDefrostTemp - fDefrostTemp)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：温度与压力必须落量程 ---*)
_bDom := TRUE;
IF (fCondTemp < DL_LCT_T_MIN) OR (fCondTemp > DL_LCT_T_MAX) THEN _bDom := FALSE; END_IF
IF (fCondPress < DL_LCT_ZERO) OR (fCondPress > DL_LCT_P_MAX) THEN _bDom := FALSE; END_IF
IF (fDefrostTemp < DL_LCT_ZERO) OR (fDefrostTemp > DL_LCT_T_DEF_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜意图计算：化霜阀位（按介质温度单向前馈，R22） ---*)
_fValve := DL_LCT_VALVE_K * (fDefrostTemp - DL_LCT_T_DEF_MIN);
IF _fValve < DL_LCT_ZERO THEN _fValve := DL_LCT_ZERO; END_IF
IF _fValve > DL_LCT_VALVE_MAX THEN _fValve := DL_LCT_VALVE_MAX; END_IF

(*--- 段 7｜成因复核：六成因各自独立码位（R190） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9461;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9462;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF
IF (fDefrostTemp < DL_LCT_T_DEF_MIN) AND (NOT _bFault) AND (_ePhase = E_DL_LctThawPhase.eLctMelt) THEN
    _uCode  := 9466;                                        // 故障级：化霜热量不足
    _bFault := TRUE;
END_IF
IF (fCondPress > DL_LCT_P_TRIP) AND (NOT _bFault) AND (_ePhase = E_DL_LctThawPhase.eLctRevac) THEN
    _uCode  := 9469;                                        // 故障级：真空泵失效
    _bFault := TRUE;
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_LctThawPhase.eLctIdle :
        _fValve := DL_LCT_ZERO;
        IF bEnable AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_LctThawPhase.eLctMelt;
        END_IF
    E_DL_LctThawPhase.eLctMelt :
        (* 化霜相：加热阀按介质温度前馈，冷阱回到 +5 degC 以上才转排水 *)
        IF fCondTemp >= DL_LCT_T_MELT_OK THEN
            _ePhase := E_DL_LctThawPhase.eLctDrain;
        END_IF
        IF tonMelt.Q AND (NOT _bFault) THEN
            _uCode  := 9467;                                // 故障级：化霜不彻底
            _bFault := TRUE;
        END_IF
    E_DL_LctThawPhase.eLctDrain :
        (* 排水相：关加热阀，驻留排净融水，防复抽时回冻 *)
        _fValve := DL_LCT_ZERO;
        IF tonDrain.Q AND (NOT _bFault) THEN
            IF fCondTemp >= DL_LCT_T_MELT_OK THEN
                _ePhase := E_DL_LctThawPhase.eLctRevac;
            ELSE
                _uCode  := 9464;                            // 故障级：排水相超时
                _bFault := TRUE;
            END_IF
        END_IF
    E_DL_LctThawPhase.eLctRevac :
        (* 复抽真空相：加热阀保持零，压力到 0.5 mbar 才放行下一批 *)
        _fValve := DL_LCT_ZERO;
        IF fCondPress <= DL_LCT_P_VAC THEN
            _bReadyL := TRUE;                               // 放行锁存置位
            _ePhase  := E_DL_LctThawPhase.eLctReady;
        END_IF
        IF tonRevac.Q AND (NOT _bFault) AND (fCondPress > DL_LCT_P_VAC) THEN
            _uCode  := 9468;                                // 故障级：复抽未达标
            _bFault := TRUE;
        END_IF
    E_DL_LctThawPhase.eLctReady :
        (* 待运行相：放行锁存保持，撤使能回空闲 *)
        _fValve  := DL_LCT_ZERO;
        _bReadyL := TRUE;
        _uCode   := 9460;                                   // 信息级：冷阱待运行
        IF NOT bEnable THEN
            _ePhase := E_DL_LctThawPhase.eLctIdle;
        END_IF
    E_DL_LctThawPhase.eLctFault :
        _fValve := DL_LCT_ZERO;                             // 故障相关加热阀
ELSE
    _uCode  := 9471;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_LctThawPhase.eLctFault;
END_CASE

(*--- 段 9｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_LctThawPhase.eLctFault) THEN
    _ePhase := E_DL_LctThawPhase.eLctFault;
END_IF

(*--- 段 10｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fValve <> _fValve) OR ((_fValve - _fValve) <> (_fValve - _fValve)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9470;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    fDefrostValveOut := 0.0;                      // 故障安全值：关化霜阀 [%]
    bReadyToRun      := FALSE;                    // 故障安全值：撤放行
    eState           := E_DL_LctThawPhase.eLctFault;
    bFault           := TRUE;
ELSE
    fDefrostValveOut := LIMIT(DL_LCT_ZERO, _fValve, DL_LCT_VALVE_MAX);
    bReadyToRun      := _bReadyL AND (_ePhase = E_DL_LctThawPhase.eLctReady);
    eState           := _ePhase;
    bFault           := FALSE;
END_IF;
END_FUNCTION_BLOCK
