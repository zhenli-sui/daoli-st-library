(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NitricAbsorberTraySeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 硝酸吸收塔塔板冷却水与液位分段时序。六相闭环：
 *                         空闲 -> 建液位 -> 通冷却水 -> 稳定确认 -> 完成 / 故障。
 *                         冷却水阀给定按「塔压越高、水温越高则阀位越大」的双因子给出，
 *                         液位四层全部进入工艺带才判塔板就绪（bTrayOk）。
 *                         工艺背景：吸收塔塔板液位过低会造成气体短路、NOx 穿透；过高则
 *                         塔板压降升高、鼓风机超流。冷却水温度高于 32 degC 时吸收率明显
 *                         下降，故必须先建液位再通冷却水，禁止反序。
 * 入参表 (Inputs)       : afTrayLevel 四层塔板液位 [%] 典型 55/55/55/55
 *                         fCwTemp     冷却水进水温度 [degC] 典型 28.0
 *                         fAbsPress   吸收塔压力 [bar] 典型 8.0
 *                         bEnable 使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : fCwValveOut 冷却水阀位 [%] ｜ bTrayOk 塔板就绪 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9120 ~ 9129，本件专属)：
 *                         9120 信息级 塔板就绪（eNatDone 相置位）
 *                         9121 故障级 入参非有限（NaN / ±Inf）
 *                         9122 故障级 组态域越界（液位 / 水温 / 压力超量程）
 *                         9123 故障级 建液位相超时（300 s）
 *                         9124 故障级 通水相超时（180 s）
 *                         9126 故障级 冷却水温高于 32 degC（吸收率劣化）
 *                         9127 故障级 任意塔板液位低于 20 %
 *                         9128 故障级 出口量非有限
 *                         9129 故障级 非法相枚举
 *                         复位沿作用域：清锁存 + 迁空闲相 + 清阀位给定（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F1 族 6/10
 *============================================================================*)
TYPE E_DL_NatTrayPhase :
(
    eNatIdle   := 0,    // 空闲等待使能 / Idle waiting for enable
    eNatFill   := 1,    // 建塔板液位 / Tray level build-up
    eNatCool   := 2,    // 通冷却水 / Cooling water admission
    eNatStable := 3,    // 稳定确认 / Stabilisation confirmation
    eNatDone   := 4,    // 完成单拍 / Completed pulse phase
    eNatFault  := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_NitricAbsorberTraySeq
VAR_INPUT
    afTrayLevel : ARRAY[0..3] OF LREAL;   // 四层塔板液位 [%] / Tray level of four trays [percent]
    fCwTemp     : LREAL;                  // 冷却水进水温度 [degC] / Cooling water inlet temperature
    fAbsPress   : LREAL;                  // 吸收塔压力 [bar] / Absorber pressure [bar]
    bEnable     : BOOL;                   // 时序使能 [-] / Sequence enable
    bReset      : BOOL;                   // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    fCwValveOut : LREAL;              // 冷却水阀位给定 [%] / Cooling water valve command [percent]
    bTrayOk     : BOOL;               // 塔板就绪 [-]/ Tray ready flag
    eState      : E_DL_NatTrayPhase;  // 当前相 [-]/ Current phase
    bFault      : BOOL;               // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    i         : INT := 0;                                    // 塔板循环索引 [-] / Tray loop index
    _ePhase   : E_DL_NatTrayPhase := E_DL_NatTrayPhase.eNatIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9120;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bOkRpt   : BOOL := FALSE;      // 就绪单拍内部位 [-] / Internal ready pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _fValve   : LREAL := 0.0;       // 阀位意图 [%] / Valve command intent [percent]
    _fLvMin   : LREAL := 0.0;       // 四层最低液位 [%] / Lowest tray level [percent]
    _bAllIn   : BOOL := FALSE;      // 四层全部在带内 [-] / All trays in band
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonFill   : TON;                // 建液位相驻留计时器 / Fill phase dwell timer
    tonCool   : TON;                // 通水相驻留计时器 / Cooling phase dwell timer
    tonStable : TON;                // 稳定相驻留计时器 / Stabilisation dwell timer
END_VAR
VAR CONSTANT
    DL_NAT_LAST      : INT := 3;       // 塔板数组上界 [-] / Last tray index
    DL_NAT_LV_OK_LO  : LREAL := 45.0;  // 液位工艺带下限 [%] / Level band floor
    DL_NAT_LV_OK_HI  : LREAL := 70.0;  // 液位工艺带上限 [%] / Level band ceiling
    DL_NAT_LV_TRIP   : LREAL := 20.0;  // 液位跳车线 [%] / Level trip line
    DL_NAT_LV_MAX    : LREAL := 100.0; // 液位量程上限 [%] / Level range ceiling
    DL_NAT_CW_T_MAX  : LREAL := 32.0;  // 冷却水温度上限 [degC] / Cooling water ceiling
    DL_NAT_CW_T_MIN  : LREAL := 5.0;   // 冷却水温度下限 [degC] / Cooling water floor
    DL_NAT_P_MIN     : LREAL := 1.0;   // 塔压量程下限 [bar] / Pressure floor
    DL_NAT_P_MAX     : LREAL := 15.0;  // 塔压量程上限 [bar] / Pressure ceiling
    DL_NAT_P_K       : LREAL := 5.0;   // 压力到阀位增益 [%/bar] / Pressure to valve gain
    DL_NAT_T_K       : LREAL := 4.0;   // 水温到阀位增益 [%/K] / Temperature to valve gain
    DL_NAT_VALVE_MAX : LREAL := 100.0; // 阀位上限 [%] / Valve ceiling
    DL_NAT_T_FILL    : TIME := T#300S; // 建液位相超时 [s] / Fill phase timeout
    DL_NAT_T_COOL    : TIME := T#180S; // 通水相超时 [s] / Cooling phase timeout
    DL_NAT_T_STABLE  : TIME := T#120S; // 稳定相驻留 [s] / Stabilisation dwell
    DL_NAT_ZERO      : LREAL := 0.0;   // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bOkRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonFill(IN := (_ePhase = E_DL_NatTrayPhase.eNatFill) AND (NOT _bFault), PT := DL_NAT_T_FILL);
tonCool(IN := (_ePhase = E_DL_NatTrayPhase.eNatCool) AND (NOT _bFault), PT := DL_NAT_T_COOL);
tonStable(IN := (_ePhase = E_DL_NatTrayPhase.eNatStable) AND (NOT _bFault), PT := DL_NAT_T_STABLE);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存 + 迁相位 + 清给定，三域同清） ---*)
IF NOT _bInit THEN
    _bInit  := TRUE;
    _ePhase := E_DL_NatTrayPhase.eNatIdle;
    _uCode  := 9120;
    _bFault := FALSE;
    _fValve := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_NatTrayPhase.eNatIdle;
    _bFault := FALSE;
    _uCode  := 9120;
    _fValve := 0.0;
END_IF

(*--- 段 4｜入参非有限闸：数组元素与标量全部双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fCwTemp <> fCwTemp) OR ((fCwTemp - fCwTemp) <> (fCwTemp - fCwTemp)) THEN _bFin := FALSE; END_IF
IF (fAbsPress <> fAbsPress) OR ((fAbsPress - fAbsPress) <> (fAbsPress - fAbsPress)) THEN _bFin := FALSE; END_IF
FOR i := 0 TO DL_NAT_LAST DO
    IF (afTrayLevel[i] <> afTrayLevel[i]) OR ((afTrayLevel[i] - afTrayLevel[i]) <> (afTrayLevel[i] - afTrayLevel[i])) THEN
        _bFin := FALSE;
    END_IF
END_FOR

(*--- 段 5｜组态域闸：液位、水温、压力必须落量程 ---*)
_bDom := TRUE;
IF (fCwTemp < DL_NAT_CW_T_MIN) OR (fCwTemp > DL_NAT_CW_T_MAX) THEN _bDom := FALSE; END_IF
IF (fAbsPress < DL_NAT_P_MIN) OR (fAbsPress > DL_NAT_P_MAX) THEN _bDom := FALSE; END_IF
FOR i := 0 TO DL_NAT_LAST DO
    IF (afTrayLevel[i] < DL_NAT_ZERO) OR (afTrayLevel[i] > DL_NAT_LV_MAX) THEN _bDom := FALSE; END_IF
END_FOR

(*--- 段 6｜意图计算：四层最低液位与就绪判定（不提前裁决，R22） ---*)
_fLvMin := DL_NAT_LV_MAX;
_bAllIn := TRUE;
FOR i := 0 TO DL_NAT_LAST DO
    IF afTrayLevel[i] < _fLvMin THEN _fLvMin := afTrayLevel[i]; END_IF
    IF (afTrayLevel[i] < DL_NAT_LV_OK_LO) OR (afTrayLevel[i] > DL_NAT_LV_OK_HI) THEN _bAllIn := FALSE; END_IF
END_FOR

(*--- 段 7｜闸位复核：不可信即锁存故障（码位与 bFault 成对，R101） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9121;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9122;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_NatTrayPhase.eNatIdle :
        _fValve := DL_NAT_ZERO;
        IF bEnable AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_NatTrayPhase.eNatFill;
        END_IF
    E_DL_NatTrayPhase.eNatFill :
        (* 建液位相：不开冷却水，液位最低层高于工艺带下限才转通水 *)
        _fValve := DL_NAT_ZERO;
        IF _fLvMin < DL_NAT_LV_TRIP THEN
            _uCode  := 9127;                                // 故障级：液位低于跳车线
            _bFault := TRUE;
        ELSE
            IF _fLvMin >= DL_NAT_LV_OK_LO THEN
                _ePhase := E_DL_NatTrayPhase.eNatCool;
            END_IF
        END_IF
        IF tonFill.Q AND (NOT _bFault) THEN
            _uCode  := 9123;                                // 故障级：建液位超时
            _bFault := TRUE;
        END_IF
    E_DL_NatTrayPhase.eNatCool :
        (* 通水相：阀位 = 压力项 + 水温项，双因子同源给出 *)
        IF fCwTemp > DL_NAT_CW_T_MAX THEN
            _uCode  := 9126;                                // 故障级：冷却水温超上限
            _bFault := TRUE;
        ELSE
            _fValve := DL_NAT_P_K * (fAbsPress - DL_NAT_P_MIN)
                     + DL_NAT_T_K * (fCwTemp - DL_NAT_CW_T_MIN);
            IF _fValve < DL_NAT_ZERO THEN _fValve := DL_NAT_ZERO; END_IF
            IF _fValve > DL_NAT_VALVE_MAX THEN _fValve := DL_NAT_VALVE_MAX; END_IF
            _ePhase := E_DL_NatTrayPhase.eNatStable;
        END_IF
        IF tonCool.Q AND (NOT _bFault) THEN
            _uCode  := 9124;                                // 故障级：通水相超时
            _bFault := TRUE;
        END_IF
    E_DL_NatTrayPhase.eNatStable :
        (* 稳定确认相：四层全部在工艺带内且驻留到才判就绪 *)
        _fValve := DL_NAT_P_K * (fAbsPress - DL_NAT_P_MIN)
                 + DL_NAT_T_K * (fCwTemp - DL_NAT_CW_T_MIN);
        IF _fValve < DL_NAT_ZERO THEN _fValve := DL_NAT_ZERO; END_IF
        IF _fValve > DL_NAT_VALVE_MAX THEN _fValve := DL_NAT_VALVE_MAX; END_IF
        IF tonStable.Q AND (NOT _bFault) AND _bAllIn THEN
            _ePhase := E_DL_NatTrayPhase.eNatDone;
        END_IF
    E_DL_NatTrayPhase.eNatDone :
        _bOkRpt := TRUE;                                    // 内部单拍置位
        _uCode  := 9120;                                    // 信息级：塔板就绪
        _ePhase := E_DL_NatTrayPhase.eNatIdle;
    E_DL_NatTrayPhase.eNatFault :
        _fValve := DL_NAT_ZERO;
ELSE
    _uCode  := 9129;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_NatTrayPhase.eNatFault;
END_CASE

(*--- 段 9｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_NatTrayPhase.eNatFault) THEN
    _ePhase := E_DL_NatTrayPhase.eNatFault;
END_IF

(*--- 段 10｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fValve <> _fValve) OR ((_fValve - _fValve) <> (_fValve - _fValve)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9128;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    fCwValveOut := 0.0;                                 // 故障安全值：关冷却水 [%]
    bTrayOk     := FALSE;                               // 故障安全值：就绪位 FALSE
    eState      := E_DL_NatTrayPhase.eNatFault;          // 故障安全相
    bFault      := TRUE;
ELSE
    fCwValveOut := LIMIT(DL_NAT_ZERO, _fValve, DL_NAT_VALVE_MAX);
    bTrayOk     := _bOkRpt;                             // 就绪脉冲单拍对外
    eState      := _ePhase;
    bFault      := FALSE;
END_IF;
END_FUNCTION_BLOCK
