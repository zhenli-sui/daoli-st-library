(*==============================================================================
 * 组件名称 (Component)  : FB_DL_LyophilVialLoadSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 冻干机小门进出料与搁板就位联锁时序。六相闭环：
 *                         空闲 -> 小门联锁检查 -> 搁板就位动作 -> 就位确认 -> 完成 / 故障。
 *                         出口 bLoadPermit 为进出料放行位（TRUE 才允许推瓶机构动作），
 *                         bShelfCmd 为搁板上升到位指令。
 *                         工艺背景：小门未关严或搁板未回原点时推瓶机构一旦动作，西林瓶会
 *                         被挤碎在门框上，碎玻璃进入冷阱是整机清洗级事故。故放行位必须
 *                         由「门关 + 搁板原点 + 有瓶到位」三条件同时成立，且必须在搁板
 *                         上升到位的确认相之后才置位，禁止提前放行。
 * 入参表 (Inputs)       : bDoorClosed 小门关到位 [-] ｜ bShelfHome 搁板在原点 [-]
 *                         bVialPresent 有瓶到位 [-] ｜ bStart 启动 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : bLoadPermit 进出料放行 [-] ｜ bShelfCmd 搁板动作指令 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9500 ~ 9509，本件专属)：
 *                         9500 信息级 就位完成（eLvlDone 相置位）
 *                         9502 故障级 小门未关到位即请求进出料
 *                         9503 故障级 搁板不在原点即请求进出料
 *                         9504 故障级 无瓶到位即请求进出料
 *                         9505 故障级 小门联锁检查相超时（20 s）
 *                         9507 故障级 就位确认相超时（60 s）
 *                         9509 故障级 非法相枚举
 *                         复位沿作用域：清锁存 + 迁空闲相 + 清放行位与搁板指令（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F3 族 25/30
 *============================================================================*)
TYPE E_DL_LvlLoadPhase :
(
    eLvlIdle    := 0,    // 空闲 / Idle
    eLvlDoorChk := 1,    // 小门联锁检查 / Door interlock check
    eLvlShelf   := 2,    // 搁板就位动作 / Shelf positioning
    eLvlConfirm := 3,    // 就位确认 / Position confirmation
    eLvlDone    := 4,    // 完成单拍 / Completed pulse phase
    eLvlFault   := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_LyophilVialLoadSeq
VAR_INPUT
    bDoorClosed  : BOOL;   // 小门关到位 [-] / Small door closed
    bShelfHome   : BOOL;   // 搁板在原点 [-] / Shelf at home position
    bVialPresent : BOOL;   // 有瓶到位 [-] / Vial present
    bStart       : BOOL;   // 启动命令 [-] / Start command
    bReset       : BOOL;   // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    bLoadPermit : BOOL;             // 进出料放行 [-]/ Load and unload permit
    bShelfCmd   : BOOL;             // 搁板动作指令 [-]/ Shelf positioning command
    eState      : E_DL_LvlLoadPhase; // 当前相 [-]/ Current phase
    bFault      : BOOL;             // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_LvlLoadPhase := E_DL_LvlLoadPhase.eLvlIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9500;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bPermit  : BOOL := FALSE;      // 放行意图 [-] / Permit intent
    _bShelf   : BOOL := FALSE;      // 搁板指令意图 [-] / Shelf command intent
    _bDoneRpt : BOOL := FALSE;      // 完成单拍内部位 [-] / Internal done pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸（本件无模拟量，恒 TRUE）[-]
    _bDom     : BOOL := FALSE;      // 联锁域闸 [-] / Interlock domain gate
    tonDoor   : TON;                // 小门检查相驻留计时器 / Door check dwell timer
    tonShelf  : TON;                // 搁板动作相驻留计时器 / Shelf dwell timer
    tonConf   : TON;                // 就位确认相驻留计时器 / Confirmation dwell timer
END_VAR
VAR CONSTANT
    DL_LVL_T_DOOR  : TIME := T#20S;   // 小门检查相超时 [s] / Door check timeout
    DL_LVL_T_SHELF : TIME := T#120S;  // 搁板动作相超时 [s] / Shelf phase timeout
    DL_LVL_T_CONF  : TIME := T#60S;   // 就位确认相超时 [s] / Confirmation timeout
    DL_LVL_ZERO    : LREAL := 0.0;    // 零基准（本件无模拟量，保留统一口径）
    DL_LVL_ONE     : LREAL := 1.0;    // 单位基准（本件无模拟量，保留统一口径）
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonDoor(IN := (_ePhase = E_DL_LvlLoadPhase.eLvlDoorChk) AND (NOT _bFault), PT := DL_LVL_T_DOOR);
tonShelf(IN := (_ePhase = E_DL_LvlLoadPhase.eLvlShelf) AND (NOT _bFault), PT := DL_LVL_T_SHELF);
tonConf(IN := (_ePhase = E_DL_LvlLoadPhase.eLvlConfirm) AND (NOT _bFault), PT := DL_LVL_T_CONF);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存 + 迁相位 + 清放行位与指令） ---*)
IF NOT _bInit THEN
    _bInit   := TRUE;
    _ePhase  := E_DL_LvlLoadPhase.eLvlIdle;
    _uCode   := 9500;
    _bFault  := FALSE;
    _bPermit := FALSE;
    _bShelf  := FALSE;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase  := E_DL_LvlLoadPhase.eLvlIdle;
    _bFault  := FALSE;
    _uCode   := 9500;
    _bPermit := FALSE;
    _bShelf  := FALSE;
END_IF

(*--- 段 4｜入参非有限闸：本件无模拟量入参，声明恒 TRUE 以保持统一闸位口径（R19） ---*)
_bFin := TRUE;

(*--- 段 5｜联锁域闸：三条件逐项判定（不合并，便于各自独立码位归因） ---*)
_bDom := bDoorClosed AND bShelfHome AND bVialPresent;

(*--- 段 6｜成因复核：三条件各自独立码位，禁共用成因（R190） ---*)
IF (NOT bDoorClosed) AND bStart AND (NOT _bFault) THEN
    _uCode  := 9502;                                        // 故障级：小门未关到位
    _bFault := TRUE;
END_IF
IF (NOT bShelfHome) AND bStart AND (NOT _bFault) THEN
    _uCode  := 9503;                                        // 故障级：搁板不在原点
    _bFault := TRUE;
END_IF
IF (NOT bVialPresent) AND bStart AND (NOT _bFault) THEN
    _uCode  := 9504;                                        // 故障级：无瓶到位
    _bFault := TRUE;
END_IF

(*--- 段 7｜状态机主体（CASE 内只写内部量，出口由段 9 统一映射） ---*)
CASE _ePhase OF
    E_DL_LvlLoadPhase.eLvlIdle :
        _bPermit := FALSE;
        _bShelf  := FALSE;
        IF bStart AND (NOT _bFault) AND _bDom THEN
            _ePhase := E_DL_LvlLoadPhase.eLvlDoorChk;
        END_IF
    E_DL_LvlLoadPhase.eLvlDoorChk :
        (* 小门联锁检查相：不放行、不动搁板，三条件仍成立才转就位动作 *)
        _bPermit := FALSE;
        _bShelf  := FALSE;
        IF _bDom THEN
            _ePhase := E_DL_LvlLoadPhase.eLvlShelf;
        END_IF
        IF tonDoor.Q AND (NOT _bFault) THEN
            _uCode  := 9505;                                // 故障级：小门检查超时
            _bFault := TRUE;
        END_IF
    E_DL_LvlLoadPhase.eLvlShelf :
        (* 就位动作相：给出搁板指令，但仍不放行推瓶机构 *)
        _bPermit := FALSE;
        _bShelf  := TRUE;
        IF tonShelf.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_LvlLoadPhase.eLvlConfirm;
        END_IF
    E_DL_LvlLoadPhase.eLvlConfirm :
        (* 就位确认相：搁板指令保持，条件复核后放行 *)
        _bShelf := TRUE;
        IF tonConf.Q AND (NOT _bFault) AND _bDom THEN
            _bPermit := TRUE;
            _ePhase  := E_DL_LvlLoadPhase.eLvlDone;
        END_IF
        IF tonConf.Q AND (NOT _bFault) AND (NOT _bDom) THEN
            _uCode  := 9507;                                // 故障级：就位确认超时
            _bFault := TRUE;
        END_IF
    E_DL_LvlLoadPhase.eLvlDone :
        _bPermit  := TRUE;                                  // 完成相保持放行
        _bShelf   := FALSE;
        _bDoneRpt := TRUE;                                  // 内部单拍置位
        _uCode    := 9500;                                  // 信息级：就位完成
        _ePhase   := E_DL_LvlLoadPhase.eLvlIdle;
    E_DL_LvlLoadPhase.eLvlFault :
        _bPermit := FALSE;                                  // 故障相禁止进出料
        _bShelf  := FALSE;
ELSE
    _uCode  := 9509;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_LvlLoadPhase.eLvlFault;
END_CASE

(*--- 段 8｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_LvlLoadPhase.eLvlFault) THEN
    _ePhase := E_DL_LvlLoadPhase.eLvlFault;
END_IF

(*--- 段 9｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
IF _bFault THEN
    bLoadPermit := FALSE;                           // 故障安全值：禁止进出料
    bShelfCmd   := FALSE;                           // 故障安全值：搁板指令撤销
    eState      := E_DL_LvlLoadPhase.eLvlFault;     // 故障安全相
    bFault      := TRUE;
ELSE
    bLoadPermit := _bPermit;                        // 放行位与内部意图同源
    bShelfCmd   := _bShelf;                         // 搁板指令与内部意图同源
    eState      := _ePhase;
    bFault      := FALSE;
END_IF;
END_FUNCTION_BLOCK
