(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AutoclaveCipDrainSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 灭菌釜 CIP 排水 - 降温 - 保压冷却时序。六相闭环：
 *                         空闲 -> 排水 -> 降温 -> 保压冷却 -> 完成 / 故障。
 *                         出口 bDrainCmd 为排水阀指令，fCoolValveOut 为冷却水阀位。
 *                         工艺背景：釜内高温水直接排入地沟会造成烫伤与管道热冲击，故必须
 *                         先排至低液位、再通冷却水降温到 60 degC 以下才允许开门；保压冷却
 *                         相用于平衡内外压差，压差未平衡即开门会吸瘪衬里。
 * 入参表 (Inputs)       : bCipReq CIP 请求 [-] ｜ fChamberTemp 釜内温度 [degC]
 *                         fSumpLevel 集水坑液位 [%] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : bDrainCmd 排水指令 [-] ｜ fCoolValveOut 冷却水阀位 [%]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9580 ~ 9589，本件专属)：
 *                         9580 信息级 CIP 排水冷却完成（eAcdDone 相置位）
 *                         9581 故障级 入参非有限（NaN / ±Inf）
 *                         9582 故障级 组态域越界（温度 / 液位超量程）
 *                         9583 故障级 排水相超时（600 s）
 *                         9584 故障级 降温相超时（900 s）
 *                         9586 故障级 集水坑液位过高（排水不畅）
 *                         9587 故障级 釜温高于 60 degC 时请求开门（热冲击）
 *                         9588 故障级 出口量非有限
 *                         9589 故障级 非法相枚举
 *                         复位沿作用域：清锁存 + 迁空闲相 + 清排水与冷却阀指令（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F3 族 29/30
 *============================================================================*)
TYPE E_DL_AcdCipPhase :
(
    eAcdIdle  := 0,    // 空闲 / Idle
    eAcdDrain := 1,    // 排水 / Draining
    eAcdCool  := 2,    // 降温 / Cooling
    eAcdHold  := 3,    // 保压冷却 / Pressure hold cooling
    eAcdDone  := 4,    // 完成单拍 / Completed pulse phase
    eAcdFault := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_AutoclaveCipDrainSeq
VAR_INPUT
    bCipReq      : BOOL;    // CIP 请求 [-] / CIP request
    fChamberTemp : LREAL;   // 釜内温度 [degC] / Chamber temperature [degC]
    fSumpLevel   : LREAL;   // 集水坑液位 [%] / Sump level [percent]
    bReset       : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    bDrainCmd     : BOOL;             // 排水指令 [-]/ Drain command
    fCoolValveOut : LREAL;            // 冷却水阀位 [%] / Cooling water valve command [percent]
    eState        : E_DL_AcdCipPhase; // 当前相 [-]/ Current phase
    bFault        : BOOL;             // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_AcdCipPhase := E_DL_AcdCipPhase.eAcdIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9580;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bDrain   : BOOL := FALSE;      // 排水指令意图 [-] / Drain command intent
    _fCool    : LREAL := 0.0;       // 冷却阀位意图 [%] / Cooling valve intent [percent]
    _bDoneRpt : BOOL := FALSE;      // 完成单拍内部位 [-] / Internal done pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonDrain  : TON;                // 排水相驻留计时器 / Drain phase dwell timer
    tonCool   : TON;                // 降温相驻留计时器 / Cooling phase dwell timer
    tonHold   : TON;                // 保压相驻留计时器 / Hold phase dwell timer
END_VAR
VAR CONSTANT
    DL_ACD_LV_DRAINED : LREAL := 5.0;     // 排空判定液位 [%] / Drained level threshold
    DL_ACD_LV_MAX     : LREAL := 100.0;   // 液位量程上限 [%] / Level range ceiling
    DL_ACD_LV_ALARM   : LREAL := 90.0;    // 集水坑高液位报警 [%] / Sump high level alarm
    DL_ACD_T_COOL_OK  : LREAL := 60.0;    // 允许开门温度 [degC] / Door open temperature
    DL_ACD_T_MIN      : LREAL := 5.0;     // 温度量程下限 [degC] / Temperature floor
    DL_ACD_T_MAX      : LREAL := 145.0;   // 温度量程上限 [degC] / Temperature ceiling
    DL_ACD_COOL_K     : LREAL := 10.0;    // 温度到阀位增益 [%/K] / Temperature to valve gain
    DL_ACD_COOL_MAX   : LREAL := 100.0;   // 冷却阀位上限 [%] / Cooling valve ceiling
    DL_ACD_T_DRAIN    : TIME := T#600S;   // 排水相超时 [s] / Drain phase timeout
    DL_ACD_T_COOL     : TIME := T#900S;   // 降温相超时 [s] / Cooling phase timeout
    DL_ACD_T_HOLD     : TIME := T#300S;   // 保压相驻留 [s] / Hold phase dwell
    DL_ACD_ZERO       : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonDrain(IN := (_ePhase = E_DL_AcdCipPhase.eAcdDrain) AND (NOT _bFault), PT := DL_ACD_T_DRAIN);
tonCool(IN := (_ePhase = E_DL_AcdCipPhase.eAcdCool) AND (NOT _bFault), PT := DL_ACD_T_COOL);
tonHold(IN := (_ePhase = E_DL_AcdCipPhase.eAcdHold) AND (NOT _bFault), PT := DL_ACD_T_HOLD);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存 + 迁相位 + 清指令，三域同清） ---*)
IF NOT _bInit THEN
    _bInit  := TRUE;
    _ePhase := E_DL_AcdCipPhase.eAcdIdle;
    _uCode  := 9580;
    _bFault := FALSE;
    _bDrain := FALSE;
    _fCool  := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_AcdCipPhase.eAcdIdle;
    _bFault := FALSE;
    _uCode  := 9580;
    _bDrain := FALSE;
    _fCool  := 0.0;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fChamberTemp <> fChamberTemp) OR ((fChamberTemp - fChamberTemp) <> (fChamberTemp - fChamberTemp)) THEN _bFin := FALSE; END_IF
IF (fSumpLevel <> fSumpLevel) OR ((fSumpLevel - fSumpLevel) <> (fSumpLevel - fSumpLevel)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：温度与液位必须落量程 ---*)
_bDom := TRUE;
IF (fChamberTemp < DL_ACD_T_MIN) OR (fChamberTemp > DL_ACD_T_MAX) THEN _bDom := FALSE; END_IF
IF (fSumpLevel < DL_ACD_ZERO) OR (fSumpLevel > DL_ACD_LV_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜成因复核：成因各自独立码位（R190） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9581;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9582;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF
IF (fSumpLevel > DL_ACD_LV_ALARM) AND (NOT _bFault) THEN
    _uCode  := 9586;                                        // 故障级：集水坑液位过高
    _bFault := TRUE;
END_IF
IF (fChamberTemp > DL_ACD_T_COOL_OK) AND (_ePhase = E_DL_AcdCipPhase.eAcdDone) AND (NOT _bFault) THEN
    _uCode  := 9587;                                        // 故障级：高温请求开门
    _bFault := TRUE;
END_IF

(*--- 段 7｜状态机主体（CASE 内只写内部量，出口由段 9 统一映射） ---*)
CASE _ePhase OF
    E_DL_AcdCipPhase.eAcdIdle :
        _bDrain := FALSE;
        _fCool  := DL_ACD_ZERO;
        IF bCipReq AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_AcdCipPhase.eAcdDrain;
        END_IF
    E_DL_AcdCipPhase.eAcdDrain :
        (* 排水相：只排水不开冷却水，液位降到排空判定值才转降温 *)
        _bDrain := TRUE;
        _fCool  := DL_ACD_ZERO;
        IF fSumpLevel <= DL_ACD_LV_DRAINED THEN
            _ePhase := E_DL_AcdCipPhase.eAcdCool;
        END_IF
        IF tonDrain.Q AND (NOT _bFault) THEN
            _uCode  := 9583;                                // 故障级：排水相超时
            _bFault := TRUE;
        END_IF
    E_DL_AcdCipPhase.eAcdCool :
        (* 降温相：冷却阀按温度比例给定，温度降到允许开门值才转保压 *)
        _bDrain := FALSE;
        _fCool  := DL_ACD_COOL_K * (fChamberTemp - DL_ACD_T_COOL_OK);
        IF _fCool < DL_ACD_ZERO THEN _fCool := DL_ACD_ZERO; END_IF
        IF _fCool > DL_ACD_COOL_MAX THEN _fCool := DL_ACD_COOL_MAX; END_IF
        IF fChamberTemp <= DL_ACD_T_COOL_OK THEN
            _ePhase := E_DL_AcdCipPhase.eAcdHold;
        END_IF
        IF tonCool.Q AND (NOT _bFault) THEN
            _uCode  := 9584;                                // 故障级：降温相超时
            _bFault := TRUE;
        END_IF
    E_DL_AcdCipPhase.eAcdHold :
        (* 保压冷却相：冷却阀保持小开度，驻留到才判完成 *)
        _bDrain := FALSE;
        _fCool  := DL_ACD_COOL_K * 0.20;
        IF tonHold.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_AcdCipPhase.eAcdDone;
        END_IF
    E_DL_AcdCipPhase.eAcdDone :
        _bDrain   := FALSE;
        _fCool    := DL_ACD_ZERO;
        _bDoneRpt := TRUE;                                  // 内部单拍置位
        _uCode    := 9580;                                  // 信息级：CIP 完成
        _ePhase   := E_DL_AcdCipPhase.eAcdIdle;
    E_DL_AcdCipPhase.eAcdFault :
        _bDrain := FALSE;                                   // 故障相停排水
        _fCool  := DL_ACD_ZERO;                             // 故障相关冷却水
ELSE
    _uCode  := 9589;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_AcdCipPhase.eAcdFault;
END_CASE

(*--- 段 8｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_AcdCipPhase.eAcdFault) THEN
    _ePhase := E_DL_AcdCipPhase.eAcdFault;
END_IF

(*--- 段 9｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fCool <> _fCool) OR ((_fCool - _fCool) <> (_fCool - _fCool)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9588;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    bDrainCmd     := FALSE;                       // 故障安全值：停排水
    fCoolValveOut := 0.0;                         // 故障安全值：关冷却水 [%]
    eState        := E_DL_AcdCipPhase.eAcdFault;  // 故障安全相
    bFault        := TRUE;
ELSE
    bDrainCmd     := _bDrain;
    fCoolValveOut := LIMIT(DL_ACD_ZERO, _fCool, DL_ACD_COOL_MAX);
    eState        := _ePhase;
    bFault        := FALSE;
END_IF;
END_FUNCTION_BLOCK
