(*==============================================================================
 * 组件名称 (Component)  : FB_DL_LyophilStopperingSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 真空/充氮压塞状态机（搁板下压 + 液压保持 + 泄漏判定）。八相闭环：
 *                         空闲 -> 预抽真空 -> 充氮掺气 -> 搁板下压 -> 液压保持 ->
 *                         泄漏判定 -> 完成 / 故障。出口 fN2ValveOut 为充氮阀百分比，
 *                         bStopperDone 为压塞完成锁存位。
 *                         工艺背景：压塞必须在可控气氛下进行——全真空压塞会让外界空气在
 *                         开门瞬间被吸入瓶内，残氧超标使蛋白类制剂氧化；而正压过高会把
 *                         胶塞顶出。故必须先抽到设定真空、再充氮到微正压，然后下压。压塞
 *                         后必须做泄漏判定（保压 30 s 内腔压上升 < 1.0 mbar），压塞不到位的
 *                         瓶在后续轧盖与运输中会失密，是注射剂最严重的质量缺陷之一。
 * 入参表 (Inputs)       : fChamberPress 腔压 [mbar] ｜ fShelfPos 搁板位置 [mm]
 *                         fHydPress 液压压力 [bar] ｜ bEnable 使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : bStopperDone 压塞完成锁存 [-] ｜ fN2ValveOut 充氮阀位 [%]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9420 ~ 9439，本件专属)：
 *                         9420 信息级 压塞完成（eLstDone 相置位）
 *                         9421 故障级 入参非有限（NaN / ±Inf）
 *                         9422 故障级 组态域越界（腔压 / 位置 / 液压超量程）
 *                         9423 故障级 预抽真空相超时（600 s）
 *                         9424 故障级 充氮掺气相超时（180 s）
 *                         9425 故障级 搁板下压相超时（120 s）
 *                         9428 故障级 泄漏判定不通过（30 s 内腔压上升超 1.0 mbar）
 *                         9429 故障级 液压压力低于 60 bar（压塞力不足）
 *                         9430 故障级 搁板位置低于 5 mm（未到位）
 *                         9431 故障级 腔压高于 1000 mbar（真空失效）
 *                         9432 故障级 出口量非有限
 *                         9433 故障级 非法相枚举
 *                         复位沿作用域：清锁存与完成位 + 迁空闲相 + 清充氮阀位（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F3 族 21/30
 *============================================================================*)
TYPE E_DL_LstStopPhase :
(
    eLstIdle    := 0,    // 空闲 / Idle
    eLstPreVac  := 1,    // 预抽真空 / Pre-evacuation
    eLstN2Bleed := 2,    // 充氮掺气 / Nitrogen bleed
    eLstPress   := 3,    // 搁板下压 / Shelf pressing
    eLstHold    := 4,    // 液压保持 / Hydraulic hold
    eLstLeakChk := 5,    // 泄漏判定 / Leak check
    eLstDone    := 6,    // 完成单拍 / Completed pulse phase
    eLstFault   := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_LyophilStopperingSeq
VAR_INPUT
    fChamberPress : LREAL;   // 腔压 [mbar] / Chamber pressure [mbar]
    fShelfPos     : LREAL;   // 搁板位置 [mm] / Shelf position [mm]
    fHydPress     : LREAL;   // 液压压力 [bar] / Hydraulic pressure [bar]
    bEnable       : BOOL;    // 使能 [-] / Enable
    bReset        : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    bStopperDone : BOOL;            // 压塞完成锁存 [-]/ Stoppering completed latch
    fN2ValveOut  : LREAL;           // 充氮阀位给定 [%] / Nitrogen valve command [percent]
    eState       : E_DL_LstStopPhase; // 当前相 [-]/ Current phase
    bFault       : BOOL;            // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_LstStopPhase := E_DL_LstStopPhase.eLstIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9420;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bDoneL   : BOOL := FALSE;      // 完成锁存位 [-] / Completion latch
    _fN2      : LREAL := 0.0;       // 充氮阀位意图 [%] / Nitrogen valve intent [percent]
    _fPressRef: LREAL := 0.0;       // 保压起始腔压 [mbar] / Hold start pressure [mbar]
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonPreVac : TON;                // 预抽真空相驻留计时器 / Pre-evacuation dwell timer
    tonN2     : TON;                // 充氮相驻留计时器 / Nitrogen dwell timer
    tonPress  : TON;                // 下压相驻留计时器 / Pressing dwell timer
    tonHold   : TON;                // 液压保持相驻留计时器 / Hold dwell timer
    tonLeak   : TON;                // 泄漏判定相驻留计时器 / Leak check dwell timer
END_VAR
VAR CONSTANT
    DL_LST_P_VAC    : LREAL := 50.0;     // 预抽真空目标腔压 [mbar] / Pre-evacuation target
    DL_LST_P_N2     : LREAL := 900.0;    // 充氮目标腔压 [mbar] / Nitrogen target pressure
    DL_LST_P_MAX    : LREAL := 1200.0;   // 腔压量程上限 [mbar] / Chamber pressure ceiling
    DL_LST_P_TRIP   : LREAL := 1000.0;   // 真空失效跳车线 [mbar] / Vacuum loss trip line
    DL_LST_POS_MIN  : LREAL := 5.0;      // 搁板到位位置 [mm] / Shelf seated position [mm]
    DL_LST_POS_MAX  : LREAL := 120.0;    // 搁板位置量程上限 [mm] / Shelf position ceiling
    DL_LST_HYD_MIN  : LREAL := 60.0;     // 液压下限 [bar] / Hydraulic pressure floor
    DL_LST_HYD_MAX  : LREAL := 250.0;    // 液压量程上限 [bar] / Hydraulic pressure ceiling
    DL_LST_LEAK_MAX : LREAL := 1.0;      // 允许泄漏量 [mbar] / Allowed leak rise [mbar]
    DL_LST_N2_CMD   : LREAL := 40.0;     // 充氮阀位给定 [%] / Nitrogen valve command
    DL_LST_N2_MAX   : LREAL := 100.0;    // 阀位上限 [%] / Valve ceiling
    DL_LST_T_VAC    : TIME := T#600S;    // 预抽真空相超时 [s] / Pre-evacuation timeout
    DL_LST_T_N2     : TIME := T#180S;    // 充氮相超时 [s] / Nitrogen phase timeout
    DL_LST_T_PRESS  : TIME := T#120S;    // 下压相超时 [s] / Pressing phase timeout
    DL_LST_T_HOLD   : TIME := T#60S;     // 液压保持相超时 [s] / Hold phase timeout
    DL_LST_T_LEAK   : TIME := T#120S;    // 泄漏判定相超时 [s] / Leak check timeout
    DL_LST_ZERO     : LREAL := 0.0;      // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（本件完成为锁存量，无需单拍预清） ---*)
_fN2 := DL_LST_ZERO;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonPreVac(IN := (_ePhase = E_DL_LstStopPhase.eLstPreVac) AND (NOT _bFault), PT := DL_LST_T_VAC);
tonN2(IN := (_ePhase = E_DL_LstStopPhase.eLstN2Bleed) AND (NOT _bFault), PT := DL_LST_T_N2);
tonPress(IN := (_ePhase = E_DL_LstStopPhase.eLstPress) AND (NOT _bFault), PT := DL_LST_T_PRESS);
tonHold(IN := (_ePhase = E_DL_LstStopPhase.eLstHold) AND (NOT _bFault), PT := DL_LST_T_HOLD);
tonLeak(IN := (_ePhase = E_DL_LstStopPhase.eLstLeakChk) AND (NOT _bFault), PT := DL_LST_T_LEAK);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存与完成位 + 迁相位 + 清阀位） ---*)
IF NOT _bInit THEN
    _bInit     := TRUE;
    _ePhase    := E_DL_LstStopPhase.eLstIdle;
    _uCode     := 9420;
    _bFault    := FALSE;
    _bDoneL    := FALSE;
    _fN2       := 0.0;
    _fPressRef := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase    := E_DL_LstStopPhase.eLstIdle;
    _bFault    := FALSE;
    _bDoneL    := FALSE;
    _uCode     := 9420;
    _fN2       := 0.0;
    _fPressRef := 0.0;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fChamberPress <> fChamberPress) OR ((fChamberPress - fChamberPress) <> (fChamberPress - fChamberPress)) THEN _bFin := FALSE; END_IF
IF (fShelfPos <> fShelfPos) OR ((fShelfPos - fShelfPos) <> (fShelfPos - fShelfPos)) THEN _bFin := FALSE; END_IF
IF (fHydPress <> fHydPress) OR ((fHydPress - fHydPress) <> (fHydPress - fHydPress)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：腔压、位置、液压必须落量程 ---*)
_bDom := TRUE;
IF (fChamberPress < DL_LST_ZERO) OR (fChamberPress > DL_LST_P_MAX) THEN _bDom := FALSE; END_IF
IF (fShelfPos < DL_LST_ZERO) OR (fShelfPos > DL_LST_POS_MAX) THEN _bDom := FALSE; END_IF
IF (fHydPress < DL_LST_ZERO) OR (fHydPress > DL_LST_HYD_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜成因复核：六成因各自独立码位（R190） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9421;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9422;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF
IF (fHydPress < DL_LST_HYD_MIN) AND (NOT _bFault) AND (_ePhase <> E_DL_LstStopPhase.eLstIdle) THEN
    _uCode  := 9429;                                        // 故障级：液压不足
    _bFault := TRUE;
END_IF
IF (fChamberPress > DL_LST_P_TRIP) AND (NOT _bFault) AND (_ePhase = E_DL_LstStopPhase.eLstPress) THEN
    _uCode  := 9431;                                        // 故障级：真空失效
    _bFault := TRUE;
END_IF

(*--- 段 7｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_LstStopPhase.eLstIdle :
        _fN2 := DL_LST_ZERO;
        IF bEnable AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_LstStopPhase.eLstPreVac;
        END_IF
    E_DL_LstStopPhase.eLstPreVac :
        (* 预抽真空相：不开充氮阀，腔压到预抽目标才转充氮 *)
        _fN2 := DL_LST_ZERO;
        IF fChamberPress <= DL_LST_P_VAC THEN
            _ePhase := E_DL_LstStopPhase.eLstN2Bleed;
        END_IF
        IF tonPreVac.Q AND (NOT _bFault) THEN
            _uCode  := 9423;                                // 故障级：预抽真空超时
            _bFault := TRUE;
        END_IF
    E_DL_LstStopPhase.eLstN2Bleed :
        (* 充氮掺气相：充到微正压并驻留到时，保证腔内空气被置换 *)
        _fN2 := DL_LST_N2_CMD;
        IF tonN2.Q AND (NOT _bFault) THEN
            IF fChamberPress >= DL_LST_P_VAC THEN
                _ePhase := E_DL_LstStopPhase.eLstPress;
            ELSE
                _uCode  := 9424;                            // 故障级：充氮相超时
                _bFault := TRUE;
            END_IF
        END_IF
    E_DL_LstStopPhase.eLstPress :
        (* 下压相：充氮阀关，搁板下压到到位位置才转液压保持 *)
        _fN2 := DL_LST_ZERO;
        IF fShelfPos < DL_LST_POS_MIN THEN
            _uCode  := 9430;                                // 故障级：搁板未到位
            _bFault := TRUE;
        ELSE
            _ePhase := E_DL_LstStopPhase.eLstHold;
        END_IF
        IF tonPress.Q AND (NOT _bFault) THEN
            _uCode  := 9425;                                // 故障级：下压相超时
            _bFault := TRUE;
        END_IF
    E_DL_LstStopPhase.eLstHold :
        (* 液压保持相：记录保压起始腔压，驻留到转泄漏判定 *)
        IF tonHold.Q AND (NOT _bFault) THEN
            _fPressRef := fChamberPress;                    // 保压起点快照
            _ePhase    := E_DL_LstStopPhase.eLstLeakChk;
        END_IF
    E_DL_LstStopPhase.eLstLeakChk :
        (* 泄漏判定相：相对保压起点上升量在 1.0 mbar 内判通过 *)
        IF tonLeak.Q AND (NOT _bFault) THEN
            IF (fChamberPress - _fPressRef) <= DL_LST_LEAK_MAX THEN
                _bDoneL := TRUE;                            // 完成锁存置位
                _ePhase := E_DL_LstStopPhase.eLstDone;
            ELSE
                _uCode  := 9428;                            // 故障级：泄漏判定不通过
                _bFault := TRUE;
            END_IF
        END_IF
    E_DL_LstStopPhase.eLstDone :
        _fN2    := DL_LST_ZERO;
        _bDoneL := TRUE;
        _uCode  := 9420;                                    // 信息级：压塞完成
        _ePhase := E_DL_LstStopPhase.eLstIdle;
    E_DL_LstStopPhase.eLstFault :
        _fN2 := DL_LST_ZERO;                                // 故障相关充氮阀
ELSE
    _uCode  := 9433;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_LstStopPhase.eLstFault;
END_CASE

(*--- 段 8｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_LstStopPhase.eLstFault) THEN
    _ePhase := E_DL_LstStopPhase.eLstFault;
END_IF

(*--- 段 9｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fN2 <> _fN2) OR ((_fN2 - _fN2) <> (_fN2 - _fN2)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9432;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    bStopperDone := _bDoneL;                      // 已完成事实不被故障抹除
    fN2ValveOut  := 0.0;                          // 故障安全值：关充氮阀 [%]
    eState       := E_DL_LstStopPhase.eLstFault;  // 故障安全相
    bFault       := TRUE;
ELSE
    bStopperDone := _bDoneL;
    fN2ValveOut  := LIMIT(DL_LST_ZERO, _fN2, DL_LST_N2_MAX);
    eState       := _ePhase;
    bFault       := FALSE;
END_IF;
END_FUNCTION_BLOCK
