(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BlackLiquorEvapTrainSeq
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 多效蒸发效体逐级投用与切出、出效固形物终点时序。八相闭环：
 *                         空闲 -> 暖效 -> 一效 -> 二效 -> 三效 -> 终点确认 -> 完成 / 故障。
 *                         工艺背景：效体必须逐级往后投用（一效过热结垢、效间真空不匹配会使蒸汽
 *                         倒流），故每级核温度；终点取末效固形物且要求各效单调递增，否则判串液。
 *                         阀位由「投用效数 _iOn + 级位 _fLvl」统一映射，避免五处重复赋值。
 * 入参表 (Inputs)       : afEffectTemp 四效温度 [degC] ｜ afSolids 四效固形物 [%]
 *                         fVacuum 末效真空度 [bar abs] ｜ bEnable 使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : afSteamValveOut[0..3] 四效蒸汽阀位 [%] ｜ bTargetReached 出效达标 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 量纲 (Units)          : 温度 degC；阀位与固形物为百分数 0~100；真空 bar abs；时间 TIME。
 *                         阀位级位算例：暖效 60x0.5=30 %，单效投用 60 %，终点提浓 85 %。
 * 码位表 (Codes 段 9620 ~ 9633，本件专属，逐码有真实赋值点)：
 *                         9620 信息 出效达标 ｜ 9621 故障 入参非有限（NaN/±Inf）
 *                         9622 故障 组态域越界 ｜ 9623 故障 暖效相超时 1800 s
 *                         9624 故障 一效超时 900 s ｜ 9625 故障 二效超时 900 s
 *                         9626 故障 三效超时 900 s ｜ 9628 故障 效温超 145 degC
 *                         9629 故障 真空高于 0.35 bar abs ｜ 9630 故障 未达固形物 65 %
 *                         9631 故障 效间固形物非单调 ｜ 9632 故障 出口量非有限
 *                         9633 故障 非法相枚举
 *                         复位沿作用域：清锁存与达标位 + 迁空闲相 + 清四效阀位（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F4 族 31/40
 *============================================================================*)
TYPE E_DL_BetEvapPhase :
(
    eBetIdle   := 0,    // 空闲 / Idle
    eBetWarm   := 1,    // 暖效 / Effect warm-up
    eBetE1     := 2,    // 一效投用 / First effect in service
    eBetE2     := 3,    // 二效投用 / Second effect in service
    eBetE3     := 4,    // 三效投用 / Third effect in service
    eBetTarget := 5,    // 终点确认 / End point confirmation
    eBetDone   := 6,    // 完成单拍 / Completed pulse phase
    eBetFault  := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_BlackLiquorEvapTrainSeq
VAR_INPUT
    afEffectTemp : ARRAY[0..3] OF LREAL;   // 四效温度 [degC] / Effect temperatures [degC]
    afSolids     : ARRAY[0..3] OF LREAL;   // 四效固形物 [%] / Effect dry solids [percent]
    fVacuum      : LREAL;                  // 末效真空度 [bar abs] / Last effect vacuum [bar abs]
    bEnable      : BOOL;                   // 使能 [-] / Enable
    bReset       : BOOL;                   // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    afSteamValveOut : ARRAY[0..3] OF LREAL; // 四效蒸汽阀位 [%] / Steam valve commands [percent]
    bTargetReached  : BOOL;                 // 出效固形物达标 [-]/ Target solids reached
    eState          : E_DL_BetEvapPhase;    // 当前相 [-]/ Current phase
    bFault          : BOOL;                 // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    i         : INT := 0;                                    // 效体循环索引 [-] / Effect loop index
    _ePhase   : E_DL_BetEvapPhase := E_DL_BetEvapPhase.eBetIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9620;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bTargL   : BOOL := FALSE;      // 达标锁存位 [-] / Target reached latch
    _iOn      : INT := -1;          // 已投用效数上标 [-] / Last effect index in service
    _fLvl     : LREAL := 0.0;       // 投用效位级位 [%] / Command level for served effects [%]
    _afValve  : ARRAY[0..3] OF LREAL; // 四效阀位意图 [%] / Valve command intents [percent]
    _fTempMax : LREAL := 0.0;       // 最高效温 [degC] / Highest effect temperature [degC]
    _bMono    : BOOL := FALSE;      // 固形物单调递增 [-] / Solids monotonic
    _bDoneRpt : BOOL := FALSE;      // 完成单拍内部位 [-] / Internal done pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bClr     : BOOL := FALSE;      // 清零许可（首扫或复位沿）[-] / Clear permit
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonWarm   : TON;                // 暖效相驻留计时器 / Warm-up dwell timer
    tonE1     : TON;                // 一效投用相驻留计时器 / First effect dwell timer
    tonE2     : TON;                // 二效投用相驻留计时器 / Second effect dwell timer
    tonE3     : TON;                // 三效投用相驻留计时器 / Third effect dwell timer
    tonTarg   : TON;                // 终点确认相驻留计时器 / Target dwell timer
END_VAR
VAR CONSTANT
    DL_BET_LAST    : INT := 3;        // 效体数组上界 [-] / Last effect index
    DL_BET_T_MAX   : LREAL := 145.0;  // 效温上限 [degC] / Effect temperature ceiling
    DL_BET_T_RANGE : LREAL := 200.0;  // 效温量程上限 [degC] / Effect temperature range ceiling
    DL_BET_T_START : LREAL := 60.0;   // 起效温度下限 [degC] / Start-up temperature floor
    DL_BET_S_MAX   : LREAL := 85.0;   // 固形物量程上限 [%] / Solids range ceiling
    DL_BET_S_TARG  : LREAL := 65.0;   // 出效固形物目标 [%] / Target outlet solids [percent]
    DL_BET_VAC_MAX : LREAL := 0.35;   // 末效真空度上限 [bar abs] / Vacuum ceiling [bar abs]
    DL_BET_VAC_RNG : LREAL := 1.2;    // 真空度量程上限 [bar abs] / Vacuum range ceiling
    DL_BET_VALVE_E : LREAL := 60.0;   // 单效蒸汽阀位给定 [%] / Per effect valve command
    DL_BET_VALVE_H : LREAL := 85.0;   // 终点相阀位给定 [%] / Target phase valve command
    DL_BET_VALVE_MX: LREAL := 100.0;  // 阀位上限 [%] / Valve ceiling
    DL_BET_T_WARM  : TIME := T#1800S; // 暖效相超时 [s] / Warm-up phase timeout
    DL_BET_T_EFF   : TIME := T#900S;  // 单效投用相超时 [s] / Per effect phase timeout
    DL_BET_T_TARG  : TIME := T#1200S; // 终点相超时 [s] / Target phase timeout
    DL_BET_ZERO    : LREAL := 0.0;    // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonWarm(IN := (_ePhase = E_DL_BetEvapPhase.eBetWarm) AND (NOT _bFault), PT := DL_BET_T_WARM);
tonE1(IN := (_ePhase = E_DL_BetEvapPhase.eBetE1) AND (NOT _bFault), PT := DL_BET_T_EFF);
tonE2(IN := (_ePhase = E_DL_BetEvapPhase.eBetE2) AND (NOT _bFault), PT := DL_BET_T_EFF);
tonE3(IN := (_ePhase = E_DL_BetEvapPhase.eBetE3) AND (NOT _bFault), PT := DL_BET_T_EFF);
tonTarg(IN := (_ePhase = E_DL_BetEvapPhase.eBetTarget) AND (NOT _bFault), PT := DL_BET_T_TARG);

(*--- 段 3｜首扫初始化与复位沿（同一清零段，作用域三域同清） ---*)
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
_bClr     := (NOT _bInit) OR _bRstEdge;
_bInit    := TRUE;
IF _bClr THEN
    _ePhase := E_DL_BetEvapPhase.eBetIdle;                  // 相位域清零
    _bFault := FALSE;                                       // 锁存域清零
    _bTargL := FALSE;                                       // 达标锁存清零
    _iOn    := -1;                                          // 投用效数清零
    _fLvl   := DL_BET_ZERO;                                 // 级位清零
    _uCode  := 9620;
    FOR i := 0 TO DL_BET_LAST DO
        _afValve[i] := DL_BET_ZERO;                         // 累计量域清零：四效阀位
    END_FOR
END_IF

(*--- 段 4｜入参非有限闸：两个数组逐元素 + 标量（R19 / R79） ---*)
_bFin := TRUE;
IF (fVacuum <> fVacuum) OR ((fVacuum - fVacuum) <> (fVacuum - fVacuum)) THEN _bFin := FALSE; END_IF
FOR i := 0 TO DL_BET_LAST DO
    IF (afEffectTemp[i] <> afEffectTemp[i]) OR ((afEffectTemp[i] - afEffectTemp[i]) <> (afEffectTemp[i] - afEffectTemp[i])) THEN _bFin := FALSE; END_IF
    IF (afSolids[i] <> afSolids[i]) OR ((afSolids[i] - afSolids[i]) <> (afSolids[i] - afSolids[i])) THEN _bFin := FALSE; END_IF
END_FOR

(*--- 段 5｜组态域闸：温度、固形物、真空必须落量程 ---*)
_bDom := TRUE;
IF (fVacuum < DL_BET_ZERO) OR (fVacuum > DL_BET_VAC_RNG) THEN _bDom := FALSE; END_IF
FOR i := 0 TO DL_BET_LAST DO
    IF (afEffectTemp[i] < DL_BET_ZERO) OR (afEffectTemp[i] > DL_BET_T_RANGE) THEN _bDom := FALSE; END_IF
    IF (afSolids[i] < DL_BET_ZERO) OR (afSolids[i] > DL_BET_S_MAX) THEN _bDom := FALSE; END_IF
END_FOR

(*--- 段 6｜意图计算：最高效温与固形物单调性（全部算完再裁决，R22） ---*)
_fTempMax := DL_BET_ZERO;
FOR i := 0 TO DL_BET_LAST DO
    IF afEffectTemp[i] > _fTempMax THEN _fTempMax := afEffectTemp[i]; END_IF
END_FOR
_bMono := TRUE;
FOR i := 0 TO DL_BET_LAST - 1 DO
    IF afSolids[i] >= afSolids[i + 1] THEN _bMono := FALSE; END_IF
END_FOR

(*--- 段 7｜成因复核：五成因各自独立码位（R190） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode := 9621; _bFault := TRUE;                        // 故障级：入参非有限
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode := 9622; _bFault := TRUE;                        // 故障级：组态域越界
END_IF
IF (_fTempMax > DL_BET_T_MAX) AND (NOT _bFault) THEN
    _uCode := 9628; _bFault := TRUE;                        // 故障级：效温过高
END_IF
IF (fVacuum > DL_BET_VAC_MAX) AND (NOT _bFault) THEN
    _uCode := 9629; _bFault := TRUE;                        // 故障级：真空不足
END_IF
IF (NOT _bMono) AND (NOT _bFault) AND (_ePhase = E_DL_BetEvapPhase.eBetTarget) THEN
    _uCode := 9631; _bFault := TRUE;                        // 故障级：效间串液
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部意图量，出口由末段统一映射） ---*)
CASE _ePhase OF
    E_DL_BetEvapPhase.eBetIdle :
        _iOn := -1; _fLvl := DL_BET_ZERO;                   // 全关：无投用效
        IF bEnable AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_BetEvapPhase.eBetWarm;
        END_IF
    E_DL_BetEvapPhase.eBetWarm :
        (* 暖效相：只开一效半级位，效温到起效温度才逐级投用 *)
        _iOn := 0; _fLvl := DL_BET_VALVE_E * 0.50;          // 暖效半级位 60 x 0.5 = 30 %
        IF afEffectTemp[0] >= DL_BET_T_START THEN
            _ePhase := E_DL_BetEvapPhase.eBetE1;
        END_IF
        IF tonWarm.Q AND (NOT _bFault) THEN
            _uCode := 9623; _bFault := TRUE;                // 故障级：暖效相超时
        END_IF
    E_DL_BetEvapPhase.eBetE1 :
        (* 一效投用相：一效满级位，二效尚未投用 *)
        _iOn := 0; _fLvl := DL_BET_VALVE_E;                 // 一效 60 %
        IF afEffectTemp[1] >= DL_BET_T_START THEN
            _ePhase := E_DL_BetEvapPhase.eBetE2;
        END_IF
        IF tonE1.Q AND (NOT _bFault) THEN
            _uCode := 9624; _bFault := TRUE;                // 故障级：一效投用超时
        END_IF
    E_DL_BetEvapPhase.eBetE2 :
        (* 二效投用相：一、二效投用，三效未投 *)
        _iOn := 1; _fLvl := DL_BET_VALVE_E;                 // 一、二效各 60 %
        IF afEffectTemp[2] >= DL_BET_T_START THEN
            _ePhase := E_DL_BetEvapPhase.eBetE3;
        END_IF
        IF tonE2.Q AND (NOT _bFault) THEN
            _uCode := 9625; _bFault := TRUE;                // 故障级：二效投用超时
        END_IF
    E_DL_BetEvapPhase.eBetE3 :
        (* 三效投用相：三效投用，末效随之带起 *)
        _iOn := 2; _fLvl := DL_BET_VALVE_E;                 // 一至三效各 60 %
        IF afEffectTemp[3] >= DL_BET_T_START THEN
            _ePhase := E_DL_BetEvapPhase.eBetTarget;
        END_IF
        IF tonE3.Q AND (NOT _bFault) THEN
            _uCode := 9626; _bFault := TRUE;                // 故障级：三效投用超时
        END_IF
    E_DL_BetEvapPhase.eBetTarget :
        (* 终点确认相：四效满负荷提浓，末效固形物到目标即达标 *)
        _iOn := DL_BET_LAST; _fLvl := DL_BET_VALVE_H;       // 四效提浓各 85 %
        IF tonTarg.Q AND (NOT _bFault) THEN
            IF afSolids[3] >= DL_BET_S_TARG THEN
                _bTargL := TRUE;                            // 达标锁存置位
                _ePhase := E_DL_BetEvapPhase.eBetDone;
            ELSE
                _uCode := 9630; _bFault := TRUE;            // 故障级：未达终点
            END_IF
        END_IF
    E_DL_BetEvapPhase.eBetDone :
        _iOn := -1; _fLvl := DL_BET_ZERO;                   // 完成后全关
        _bTargL   := TRUE;
        _bDoneRpt := TRUE;                                  // 内部单拍置位
        _uCode    := 9620;                                  // 信息级：出效达标
        _ePhase   := E_DL_BetEvapPhase.eBetIdle;
    E_DL_BetEvapPhase.eBetFault :
        _iOn := -1; _fLvl := DL_BET_ZERO;                   // 故障相四效阀全关
ELSE
    _uCode := 9633; _bFault := TRUE;                        // 故障级：非法相枚举
    _ePhase := E_DL_BetEvapPhase.eBetFault;
END_CASE

(*--- 段 9｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_BetEvapPhase.eBetFault) THEN
    _ePhase := E_DL_BetEvapPhase.eBetFault;
END_IF

(*--- 段 10｜阀位意图映射：序号不超过投用上标则给级位，否则归零（本拍量，R17） ---*)
FOR i := 0 TO DL_BET_LAST DO
    IF i <= _iOn THEN
        _afValve[i] := _fLvl;
    ELSE
        _afValve[i] := DL_BET_ZERO;
    END_IF
END_FOR

(*--- 段 11｜出口统一裁决：故障分支全部出口改写安全值（R19/R23，数组逐元素） ---*)
_bOut := TRUE;
FOR i := 0 TO DL_BET_LAST DO
    IF (_afValve[i] <> _afValve[i]) OR ((_afValve[i] - _afValve[i]) <> (_afValve[i] - _afValve[i])) THEN _bOut := FALSE; END_IF
END_FOR
IF (_fLvl <> _fLvl) OR ((_fLvl - _fLvl) <> (_fLvl - _fLvl)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode := 9632; _bFault := TRUE;                        // 故障级：出口量非有限
END_IF
IF _bFault THEN
    afSteamValveOut[0] := 0.0;                      // 故障安全值：一效阀关 [%]
    afSteamValveOut[1] := 0.0;                      // 故障安全值：二效阀关 [%]
    afSteamValveOut[2] := 0.0;                      // 故障安全值：三效阀关 [%]
    afSteamValveOut[3] := 0.0;                      // 故障安全值：四效阀关 [%]
    bTargetReached     := FALSE;                    // 故障安全值：撤达标位
    eState             := E_DL_BetEvapPhase.eBetFault;
    bFault             := TRUE;
ELSE
    afSteamValveOut[0] := LIMIT(DL_BET_ZERO, _afValve[0], DL_BET_VALVE_MX);
    afSteamValveOut[1] := LIMIT(DL_BET_ZERO, _afValve[1], DL_BET_VALVE_MX);
    afSteamValveOut[2] := LIMIT(DL_BET_ZERO, _afValve[2], DL_BET_VALVE_MX);
    afSteamValveOut[3] := LIMIT(DL_BET_ZERO, _afValve[3], DL_BET_VALVE_MX);
    bTargetReached     := _bTargL OR _bDoneRpt;
    eState             := _ePhase;
    bFault             := FALSE;
END_IF;
END_FUNCTION_BLOCK
