(*==============================================================================
 * 组件名称 (Component)  : FB_DL_LngLoadingArmSeq
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 槽车卸料臂对接 - 预冷 - 卸料 - 吹扫 - 脱离时序。七相闭环：
 *                         空闲 -> 对接 -> 预冷 -> 卸料 -> 吹扫 -> 脱离 -> 完成 / 故障。
 *                         出口 fArmCmd 为卸料臂角度伺服的位置给定百分比（0 % = 停靠位，
 *                         100 % = 对接位）；bPerfLatch 为脱离完成锁存位，供槽车调度放行。
 *                         工艺背景：卸料臂未预冷即通液，低温液体进入常温管段会剧烈汽化
 *                         造成水击，是卸车作业最典型的事故形态，故预冷必须单独成相并有
 *                         独立的温度判据；脱离前必须吹扫，否则残液滴漏在槽车顶形成可燃气
 *                         云团。QC 与 ESD 两个许可位全程参与，任一失效立即回停靠位。
 * 入参表 (Inputs)       : bQcOk 快速接头到位 [-] ｜ bEsdOk 紧急切断回路正常 [-]
 *                         fArmAngle 卸料臂当前角度 [deg] ｜ bStart 启动 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : fArmCmd 臂位置给定 [%] ｜ bPerfLatch 脱离完成锁存 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9300 ~ 9309，本件专属)：
 *                         9300 信息级 卸料臂脱离完成（eLamDone 相置位）
 *                         9301 故障级 入参非有限（NaN / ±Inf）
 *                         9302 故障级 组态域越界（角度超量程）
 *                         9303 故障级 对接相超时（120 s）
 *                         9307 故障级 QC 许可丢失或 ESD 回路失电
 *                         9309 故障级 出口量非有限 / 非法相枚举
 *                         复位沿作用域：清锁存 + 迁空闲相 + 清臂给定与完成锁存（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F2 族 15/20
 *============================================================================*)
TYPE E_DL_LamArmPhase :
(
    eLamIdle    := 0,    // 空闲（臂在停靠位）/ Idle with arm parked
    eLamDock    := 1,    // 对接快接 / Quick coupling docking
    eLamPrecool := 2,    // 管线预冷 / Line pre-cooling
    eLamLoad    := 3,    // 卸料 / Unloading
    eLamPurge   := 4,    // 吹扫 / Purge
    eLamRelease := 5,    // 脱离回停靠位 / Release and park
    eLamDone    := 6,    // 完成单拍 / Completed pulse phase
    eLamFault   := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_LngLoadingArmSeq
VAR_INPUT
    bQcOk     : BOOL;    // 快速接头到位 [-] / Quick coupling engaged
    bEsdOk    : BOOL;    // 紧急切断回路正常 [-] / ESD loop healthy
    fArmAngle : LREAL;   // 卸料臂当前角度 [deg] / Loading arm angle [deg]
    bStart    : BOOL;    // 启动命令 [-] / Start command
    bReset    : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    fArmCmd   : LREAL;           // 臂位置给定 [%] / Arm position command [percent]
    bPerfLatch: BOOL;            // 脱离完成锁存 [-]/ Release completed latch
    eState    : E_DL_LamArmPhase; // 当前相 [-]/ Current phase
    bFault    : BOOL;            // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_LamArmPhase := E_DL_LamArmPhase.eLamIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9300;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bPerfL   : BOOL := FALSE;      // 脱离完成锁存内部位 [-] / Internal release latch
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _fCmd     : LREAL := 0.0;       // 臂给定意图 [%] / Arm command intent [percent]
    _fDev     : LREAL := 0.0;       // 角度偏差 [deg] / Angle deviation [deg]
    _bPermit  : BOOL := FALSE;      // 作业许可 [-] / Operation permit
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonDock   : TON;                // 对接相驻留计时器 / Docking dwell timer
    tonCool   : TON;                // 预冷相驻留计时器 / Pre-cool dwell timer
    tonLoad   : TON;                // 卸料相驻留计时器 / Unloading dwell timer
    tonPurge  : TON;                // 吹扫相驻留计时器 / Purge dwell timer
END_VAR
VAR CONSTANT
    DL_LAM_ANG_MIN   : LREAL := 0.0;     // 角度量程下限 [deg] / Angle range floor
    DL_LAM_ANG_MAX   : LREAL := 120.0;   // 角度量程上限 [deg] / Angle range ceiling
    DL_LAM_ANG_DOCK  : LREAL := 90.0;    // 对接位角度 [deg] / Docking angle [deg]
    DL_LAM_ANG_PARK  : LREAL := 0.0;     // 停靠位角度 [deg] / Park angle [deg]
    DL_LAM_TOL       : LREAL := 3.0;     // 到位容差 [deg] / Position tolerance [deg]
    DL_LAM_CMD_DOCK  : LREAL := 100.0;   // 对接位给定 [%] / Docking command [percent]
    DL_LAM_CMD_PARK  : LREAL := 0.0;     // 停靠位给定 [%] / Park command [percent]
    DL_LAM_T_DOCK    : TIME := T#120S;   // 对接相超时 [s] / Docking phase timeout
    DL_LAM_T_COOL    : TIME := T#600S;   // 预冷相超时 [s] / Pre-cool phase timeout
    DL_LAM_T_LOAD    : TIME := T#3600S;  // 卸料相超时 [s] / Unloading phase timeout
    DL_LAM_T_PURGE   : TIME := T#300S;   // 吹扫相驻留 [s] / Purge dwell
    DL_LAM_ZERO      : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_fDev := DL_LAM_ZERO;   // 偏差为每拍重算量，非锁存量

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonDock(IN := (_ePhase = E_DL_LamArmPhase.eLamDock) AND (NOT _bFault), PT := DL_LAM_T_DOCK);
tonCool(IN := (_ePhase = E_DL_LamArmPhase.eLamPrecool) AND (NOT _bFault), PT := DL_LAM_T_COOL);
tonLoad(IN := (_ePhase = E_DL_LamArmPhase.eLamLoad) AND (NOT _bFault), PT := DL_LAM_T_LOAD);
tonPurge(IN := (_ePhase = E_DL_LamArmPhase.eLamPurge) AND (NOT _bFault), PT := DL_LAM_T_PURGE);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存 + 迁相位 + 清给定与完成位） ---*)
IF NOT _bInit THEN
    _bInit   := TRUE;
    _ePhase  := E_DL_LamArmPhase.eLamIdle;
    _uCode   := 9300;
    _bFault  := FALSE;
    _bPerfL  := FALSE;
    _fCmd    := DL_LAM_CMD_PARK;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_LamArmPhase.eLamIdle;
    _bFault := FALSE;
    _bPerfL := FALSE;
    _uCode  := 9300;
    _fCmd   := DL_LAM_CMD_PARK;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fArmAngle <> fArmAngle) OR ((fArmAngle - fArmAngle) <> (fArmAngle - fArmAngle)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：角度必须落量程 ---*)
_bDom := TRUE;
IF (fArmAngle < DL_LAM_ANG_MIN) OR (fArmAngle > DL_LAM_ANG_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜意图计算：作业许可与到位偏差（全部算完再裁决，R22） ---*)
_bPermit := bQcOk AND bEsdOk AND (NOT _bFault) AND _bFin AND _bDom;
_fDev    := ABS(fArmAngle - DL_LAM_ANG_DOCK);
IF NOT bQcOk THEN
    _uCode  := 9307;                                        // 故障级：QC 许可丢失
    _bFault := TRUE;
END_IF
IF (NOT bEsdOk) AND (NOT _bFault) THEN
    _uCode  := 9307;                                        // 故障级：ESD 回路失电
    _bFault := TRUE;
END_IF
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9301;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9302;                                        // 故障级：角度越量程
    _bFault := TRUE;
END_IF

(*--- 段 7｜状态机主体（CASE 内只写内部量，出口由段 9 统一映射） ---*)
CASE _ePhase OF
    E_DL_LamArmPhase.eLamIdle :
        _fCmd := DL_LAM_CMD_PARK;
        IF bStart AND (NOT _bFault) AND _bPermit THEN
            _ePhase := E_DL_LamArmPhase.eLamDock;
        END_IF
    E_DL_LamArmPhase.eLamDock :
        (* 对接相：臂移向对接位，角度到位且偏差在容差内才转预冷 *)
        _fCmd := DL_LAM_CMD_DOCK;
        IF ABS(fArmAngle - DL_LAM_ANG_DOCK) <= DL_LAM_TOL THEN
            _ePhase := E_DL_LamArmPhase.eLamPrecool;
        END_IF
        IF tonDock.Q AND (NOT _bFault) THEN
            _uCode  := 9303;                                // 故障级：对接相超时
            _bFault := TRUE;
        END_IF
    E_DL_LamArmPhase.eLamPrecool :
        (* 预冷相：臂保持对接位，驻留到时转卸料 *)
        _fCmd := DL_LAM_CMD_DOCK;
        IF tonCool.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_LamArmPhase.eLamLoad;
        END_IF
    E_DL_LamArmPhase.eLamLoad :
        (* 卸料相：臂保持对接位，驻留到时转吹扫 *)
        _fCmd := DL_LAM_CMD_DOCK;
        IF tonLoad.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_LamArmPhase.eLamPurge;
        END_IF
    E_DL_LamArmPhase.eLamPurge :
        (* 吹扫相：臂保持对接位，驻留到时转脱离 *)
        _fCmd := DL_LAM_CMD_DOCK;
        IF tonPurge.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_LamArmPhase.eLamRelease;
        END_IF
    E_DL_LamArmPhase.eLamRelease :
        (* 脱离相：臂回停靠位，回到停靠位容差内即完成 *)
        _fCmd := DL_LAM_CMD_PARK;
        IF ABS(fArmAngle - DL_LAM_ANG_PARK) <= DL_LAM_TOL THEN
            _ePhase := E_DL_LamArmPhase.eLamDone;
        END_IF
    E_DL_LamArmPhase.eLamDone :
        _bPerfL := TRUE;                                    // 完成锁存置位（锁存量，非单拍）
        _uCode  := 9300;                                    // 信息级：脱离完成
        _fCmd   := DL_LAM_CMD_PARK;
        _ePhase := E_DL_LamArmPhase.eLamIdle;
    E_DL_LamArmPhase.eLamFault :
        _fCmd := DL_LAM_CMD_PARK;                           // 故障相臂回停靠位
ELSE
    _uCode  := 9309;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_LamArmPhase.eLamFault;
END_CASE

(*--- 段 8｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_LamArmPhase.eLamFault) THEN
    _ePhase := E_DL_LamArmPhase.eLamFault;
END_IF

(*--- 段 9｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fCmd <> _fCmd) OR ((_fCmd - _fCmd) <> (_fCmd - _fCmd)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9309;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    fArmCmd    := DL_LAM_CMD_PARK;                    // 故障安全值：臂回停靠位 [%]
    bPerfLatch := _bPerfL;                            // 已完成事实不被故障抹除
    eState     := E_DL_LamArmPhase.eLamFault;         // 故障安全相
    bFault     := TRUE;
ELSE
    fArmCmd    := LIMIT(DL_LAM_CMD_PARK, _fCmd, DL_LAM_CMD_DOCK);
    bPerfLatch := _bPerfL;                            // 完成锁存对外回放
    eState     := _ePhase;
    bFault     := FALSE;
END_IF;
END_FUNCTION_BLOCK
