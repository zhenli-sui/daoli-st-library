(*==============================================================================
 * 组件名称 (Component)  : FB_DL_LngSubmergedPumpSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 潜液泵防汽蚀启停与最小淹没深度判定。六相闭环：
 *                         空闲 -> 条件检查 -> 升速 -> 稳态运行 -> 降速停车 / 故障。
 *                         出口 fSpeedOut 为变频给定百分比，bCavLatch 为汽蚀锁存位。
 *                         工艺背景：LNG 潜液泵装在泵井内，靠液柱静压提供装置汽蚀余量
 *                         （NPSHa）。NPSHa 低于泵必需值（NPSHr，本件取 0.5 m 安全余量）
 *                         即发生汽蚀：叶轮表面气泡溃灭会造成点蚀，数月内即报废；同时
 *                         泵会剧烈振动并失去流量。故启泵前必须先核 NPSHa 与淹没深度，
 *                         运行中任一越限立即降速并锁存，锁存必须有可达的复位路径。
 * 入参表 (Inputs)       : fPumpLevel 泵井液位 [%] ｜ fNpshAvail 装置汽蚀余量 [m]
 *                         fMotorCurrent 电机电流 [A] ｜ bStart 启动 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : bPumpRun 运行许可 [-] ｜ fSpeedOut 变频给定 [%]
 *                         bCavLatch 汽蚀锁存 [-] ｜ eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9340 ~ 9349，本件专属)：
 *                         9340 信息级 泵进入稳态运行（eLspRun 相置位）
 *                         9341 故障级 入参非有限（NaN / ±Inf）
 *                         9342 故障级 组态域越界（液位 / NPSHa / 电流超量程）
 *                         9343 故障级 条件检查相超时（30 s）
 *                         9345 故障级 装置汽蚀余量低于 0.5 m（汽蚀）
 *                         9346 故障级 淹没深度不足（液位低于 15 %）
 *                         9347 故障级 电机电流超额定（过载）
 *                         9348 故障级 出口量非有限
 *                         9349 故障级 非法相枚举
 *                         复位沿作用域：清汽蚀与故障锁存 + 迁空闲相 + 清转速给定（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F2 族 17/20
 *============================================================================*)
TYPE E_DL_LspPumpPhase :
(
    eLspIdle  := 0,    // 空闲（泵停）/ Idle with pump stopped
    eLspCheck := 1,    // 启泵条件检查 / Start-up condition check
    eLspRamp  := 2,    // 升速至运行频率 / Speed ramp up
    eLspRun   := 3,    // 稳态运行 / Steady operation
    eLspStop  := 4,    // 降速停车 / Controlled stop
    eLspFault := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_LngSubmergedPumpSeq
VAR_INPUT
    fPumpLevel    : LREAL;   // 泵井液位 [%] / Pump well level [percent]
    fNpshAvail    : LREAL;   // 装置汽蚀余量 [m] / Available NPSH [m]
    fMotorCurrent : LREAL;   // 电机电流 [A] / Motor current [A]
    bStart        : BOOL;    // 启动命令 [-] / Start command
    bReset        : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    bPumpRun  : BOOL;             // 运行许可 [-]/ Run permit
    fSpeedOut : LREAL;            // 变频给定 [%] / Variable speed command [percent]
    bCavLatch : BOOL;             // 汽蚀锁存 [-]/ Cavitation latch
    eState    : E_DL_LspPumpPhase; // 当前相 [-]/ Current phase
    bFault    : BOOL;             // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_LspPumpPhase := E_DL_LspPumpPhase.eLspIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9340;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bCavL    : BOOL := FALSE;      // 汽蚀锁存位 [-] / Cavitation latch
    _bRunRpt  : BOOL := FALSE;      // 运行许可内部位 [-] / Internal run permit
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _fSpeed   : LREAL := 0.0;       // 转速给定意图 [%] / Speed command intent [percent]
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonCheck  : TON;                // 条件检查相驻留计时器 / Check phase dwell timer
    tonRamp   : TON;                // 升速相驻留计时器 / Ramp phase dwell timer
END_VAR
VAR CONSTANT
    DL_LSP_LV_MIN    : LREAL := 15.0;    // 最小淹没液位 [%] / Minimum submerged level [percent]
    DL_LSP_LV_MAX    : LREAL := 100.0;   // 液位量程上限 [%] / Level range ceiling
    DL_LSP_NPSH_MIN  : LREAL := 0.5;     // 装置汽蚀余量下限 [m] / Available NPSH floor [m]
    DL_LSP_NPSH_MAX  : LREAL := 30.0;    // 装置汽蚀余量上限 [m] / Available NPSH ceiling [m]
    DL_LSP_CUR_MAX   : LREAL := 200.0;   // 电机额定量程上限 [A] / Motor current ceiling [A]
    DL_LSP_CUR_RATED : LREAL := 160.0;   // 电机额定电流 [A] / Rated motor current [A]
    DL_LSP_SPEED_RUN : LREAL := 85.0;    // 稳态运行频率给定 [%] / Steady speed command
    DL_LSP_SPEED_RAMP: LREAL := 45.0;    // 升速中间频率给定 [%] / Ramp speed command
    DL_LSP_SPEED_MAX : LREAL := 100.0;   // 变频给定上限 [%] / Speed command ceiling
    DL_LSP_T_CHECK   : TIME := T#30S;    // 条件检查相超时 [s] / Check phase timeout
    DL_LSP_T_RAMP    : TIME := T#60S;    // 升速相超时 [s] / Ramp phase timeout
    DL_LSP_ZERO      : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bRunRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonCheck(IN := (_ePhase = E_DL_LspPumpPhase.eLspCheck) AND (NOT _bFault), PT := DL_LSP_T_CHECK);
tonRamp(IN := (_ePhase = E_DL_LspPumpPhase.eLspRamp) AND (NOT _bFault), PT := DL_LSP_T_RAMP);

(*--- 段 3｜首扫初始化与复位沿（作用域：清双锁存 + 迁相位 + 清给定，三域同清） ---*)
IF NOT _bInit THEN
    _bInit  := TRUE;
    _ePhase := E_DL_LspPumpPhase.eLspIdle;
    _uCode  := 9340;
    _bFault := FALSE;
    _bCavL  := FALSE;
    _fSpeed := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_LspPumpPhase.eLspIdle;
    _bFault := FALSE;
    _bCavL  := FALSE;
    _uCode  := 9340;
    _fSpeed := 0.0;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fPumpLevel <> fPumpLevel) OR ((fPumpLevel - fPumpLevel) <> (fPumpLevel - fPumpLevel)) THEN _bFin := FALSE; END_IF
IF (fNpshAvail <> fNpshAvail) OR ((fNpshAvail - fNpshAvail) <> (fNpshAvail - fNpshAvail)) THEN _bFin := FALSE; END_IF
IF (fMotorCurrent <> fMotorCurrent) OR ((fMotorCurrent - fMotorCurrent) <> (fMotorCurrent - fMotorCurrent)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：液位、NPSHa、电流必须落量程 ---*)
_bDom := TRUE;
IF (fPumpLevel < DL_LSP_ZERO) OR (fPumpLevel > DL_LSP_LV_MAX) THEN _bDom := FALSE; END_IF
IF (fNpshAvail < DL_LSP_NPSH_MIN) OR (fNpshAvail > DL_LSP_NPSH_MAX) THEN _bDom := FALSE; END_IF
IF (fMotorCurrent < DL_LSP_ZERO) OR (fMotorCurrent > DL_LSP_CUR_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜汽蚀与过载判定（每拍重算，锁存另置） ---*)
IF fNpshAvail < DL_LSP_NPSH_MIN THEN
    _bCavL := TRUE;                                         // 汽蚀锁存置位
    _uCode := 9345;                                         // 故障级：NPSHa 不足
    _bFault := TRUE;                                        // R45 配对置位
END_IF
IF (fPumpLevel < DL_LSP_LV_MIN) AND (NOT _bFault) THEN
    _bCavL := TRUE;                                         // 淹没不足同属汽蚀成因
    _uCode := 9346;                                         // 故障级：淹没深度不足
    _bFault := TRUE;
END_IF
IF (fMotorCurrent > DL_LSP_CUR_RATED) AND (NOT _bFault) THEN
    _uCode  := 9347;                                        // 故障级：电机过载
    _bFault := TRUE;
END_IF
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9341;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9342;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF

(*--- 段 7｜状态机主体（CASE 内只写内部量，出口由段 9 统一映射） ---*)
CASE _ePhase OF
    E_DL_LspPumpPhase.eLspIdle :
        _fSpeed := DL_LSP_ZERO;
        IF bStart AND (NOT _bFault) AND (NOT _bCavL) AND _bFin AND _bDom THEN
            _ePhase := E_DL_LspPumpPhase.eLspCheck;
        END_IF
    E_DL_LspPumpPhase.eLspCheck :
        (* 条件检查相：两个前置条件（NPSHa + 淹没深度）都满足才允许升速 *)
        _fSpeed := DL_LSP_ZERO;
        IF (fNpshAvail >= DL_LSP_NPSH_MIN) AND (fPumpLevel >= DL_LSP_LV_MIN) THEN
            _ePhase := E_DL_LspPumpPhase.eLspRamp;
        END_IF
        IF tonCheck.Q AND (NOT _bFault) THEN
            _uCode  := 9343;                                // 故障级：条件检查超时
            _bFault := TRUE;
        END_IF
    E_DL_LspPumpPhase.eLspRamp :
        (* 升速相：中间频率给定，驻留到且无故障才进稳态 *)
        _fSpeed := DL_LSP_SPEED_RAMP;
        IF tonRamp.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_LspPumpPhase.eLspRun;
        END_IF
    E_DL_LspPumpPhase.eLspRun :
        (* 稳态相：按液位单向前馈微调给定，液位高则略提转速 *)
        _fSpeed  := DL_LSP_SPEED_RUN + (fPumpLevel - DL_LSP_LV_MIN) * 0.10;
        IF _fSpeed > DL_LSP_SPEED_MAX THEN _fSpeed := DL_LSP_SPEED_MAX; END_IF
        IF _fSpeed < DL_LSP_ZERO THEN _fSpeed := DL_LSP_ZERO; END_IF
        _bRunRpt := TRUE;                                   // 单拍内部置位（信息级）
        _uCode   := 9340;                                   // 信息级：稳态运行
        IF (NOT bStart) OR _bFault THEN
            _ePhase := E_DL_LspPumpPhase.eLspStop;
        END_IF
    E_DL_LspPumpPhase.eLspStop :
        (* 降速相：给定归零后回空闲 *)
        _fSpeed := DL_LSP_ZERO;
        _ePhase := E_DL_LspPumpPhase.eLspIdle;
    E_DL_LspPumpPhase.eLspFault :
        _fSpeed := DL_LSP_ZERO;                             // 故障相强制零转速
ELSE
    _uCode  := 9349;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_LspPumpPhase.eLspFault;
END_CASE

(*--- 段 8｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_LspPumpPhase.eLspFault) THEN
    _ePhase := E_DL_LspPumpPhase.eLspFault;
END_IF

(*--- 段 9｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fSpeed <> _fSpeed) OR ((_fSpeed - _fSpeed) <> (_fSpeed - _fSpeed)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9348;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    bPumpRun  := FALSE;                                 // 故障安全值：禁止运行
    fSpeedOut := 0.0;                                   // 故障安全值：零转速给定 [%]
    bCavLatch := _bCavL;                                // 汽蚀事实锁存对外回放
    eState    := E_DL_LspPumpPhase.eLspFault;           // 故障安全相
    bFault    := TRUE;
ELSE
    bPumpRun  := (_ePhase = E_DL_LspPumpPhase.eLspRun) OR _bRunRpt;
    fSpeedOut := LIMIT(DL_LSP_ZERO, _fSpeed, DL_LSP_SPEED_MAX);
    bCavLatch := _bCavL;
    eState    := _ePhase;
    bFault    := FALSE;
END_IF;
END_FUNCTION_BLOCK
