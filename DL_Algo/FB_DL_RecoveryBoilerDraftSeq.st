(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RecoveryBoilerDraftSeq
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 碱回收炉送风配比与黑液喷枪吹扫时序。六相闭环：
 *                         空闲 -> 喷枪吹扫 -> 一二次风投用 -> 配比修正 -> 完成 / 故障。
 *                         出口 afFdFanOut[0..2] 为一次风 / 二次风 / 三次风变频给定百分比，
 *                         fNozzlePurgeOut 为喷枪吹扫阀位。
 *                         工艺背景：碱回收炉炉膛必须保持微负压（-50 ~ -150 Pa），正压会
 *                         把碱尘与可燃气体喷出造成爆燃与人员灼伤；同时三段风配比决定
 *                         还原气氛与 NOx：一次风过多会把还原区氧化、降低硫化度。故风量
 *                         必须按出口氧量与炉膛负压双闭环分配，喷枪投用前必须先吹扫。
 * 入参表 (Inputs)       : fO2Outlet 出口氧量 [%] ｜ fFurnaceDraft 炉膛负压 [Pa]
 *                         fLiquorPress 黑液喷枪压力 [bar] ｜ bEnable 使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : afFdFanOut[0..2] 三段风给定 [%] ｜ fNozzlePurgeOut 喷枪吹扫阀位 [%]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9780 ~ 9789，本件专属)：
 *                         9780 信息级 送风配比稳定（eRbdDone 相置位）
 *                         9781 故障级 入参非有限（NaN / ±Inf）
 *                         9782 故障级 组态域越界（氧量 / 负压 / 喷枪压力超量程）
 *                         9784 故障级 送风投用相超时（300 s）
 *                         9785 故障级 配比修正相超时（300 s）
 *                         9786 故障级 炉膛正压（负压高于 -20 Pa）
 *                         9787 故障级 出口氧量低于 1.5 %（还原性过强，有爆燃风险）
 *                         9788 故障级 出口量非有限
 *                         9789 故障级 非法相枚举
 *                         复位沿作用域：清锁存 + 迁空闲相 + 清三段风与吹扫阀给定（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F4 族 39/40
 *============================================================================*)
TYPE E_DL_RbdDraftPhase :
(
    eRbdIdle  := 0,    // 空闲 / Idle
    eRbdPurge := 1,    // 喷枪吹扫 / Nozzle purge
    eRbdAir   := 2,    // 送风投用 / Air admission
    eRbdTrim  := 3,    // 配比修正 / Air ratio trim
    eRbdDone  := 4,    // 完成单拍 / Completed pulse phase
    eRbdFault := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_RecoveryBoilerDraftSeq
VAR_INPUT
    fO2Outlet    : LREAL;   // 出口氧量 [%] / Outlet oxygen content [percent]
    fFurnaceDraft: LREAL;   // 炉膛负压 [Pa] / Furnace draft [Pa]
    fLiquorPress : LREAL;   // 黑液喷枪压力 [bar] / Liquor nozzle pressure [bar]
    bEnable      : BOOL;    // 使能 [-] / Enable
    bReset       : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    afFdFanOut     : ARRAY[0..2] OF LREAL; // 三段风给定 [%] / Three stage fan commands [percent]
    fNozzlePurgeOut: LREAL;                // 喷枪吹扫阀位 [%] / Nozzle purge valve command [percent]
    eState         : E_DL_RbdDraftPhase;   // 当前相 [-]/ Current phase
    bFault         : BOOL;                 // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    i         : INT := 0;                                    // 风段循环索引 [-] / Fan stage loop index
    _ePhase   : E_DL_RbdDraftPhase := E_DL_RbdDraftPhase.eRbdIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9780;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _fPri     : LREAL := 0.0;       // 一次风意图 [%] / Primary air intent [percent]
    _fSec     : LREAL := 0.0;       // 二次风意图 [%] / Secondary air intent [percent]
    _fTer     : LREAL := 0.0;       // 三次风意图 [%] / Tertiary air intent [percent]
    _fPurge   : LREAL := 0.0;       // 吹扫阀位意图 [%] / Purge valve intent [percent]
    _bDoneRpt : BOOL := FALSE;      // 完成单拍内部位 [-] / Internal done pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonPurge  : TON;                // 吹扫相驻留计时器 / Purge dwell timer
    tonAir    : TON;                // 送风相驻留计时器 / Air admission dwell timer
    tonTrim   : TON;                // 配比修正相驻留计时器 / Trim dwell timer
END_VAR
VAR CONSTANT
    DL_RBD_O2_MIN   : LREAL := 1.5;     // 出口氧量下限 [%] / Outlet oxygen floor
    DL_RBD_O2_MAX   : LREAL := 8.0;     // 出口氧量上限 [%] / Outlet oxygen ceiling
    DL_RBD_O2_SP    : LREAL := 3.5;     // 出口氧量目标 [%] / Outlet oxygen setpoint
    DL_RBD_DR_MIN   : LREAL := -400.0;  // 负压量程下限 [Pa] / Draft range floor
    DL_RBD_DR_MAX   : LREAL := 100.0;   // 负压量程上限 [Pa] / Draft range ceiling
    DL_RBD_DR_TRIP  : LREAL := -20.0;   // 正压跳车线 [Pa] / Positive pressure trip line
    DL_RBD_P_MIN    : LREAL := 1.0;     // 喷枪压力量程下限 [bar] / Nozzle pressure floor
    DL_RBD_P_MAX    : LREAL := 20.0;    // 喷枪压力量程上限 [bar] / Nozzle pressure ceiling
    DL_RBD_PRI_BASE : LREAL := 55.0;    // 一次风基准给定 [%] / Primary air base command
    DL_RBD_SEC_RATIO: LREAL := 0.60;    // 二次风相对一次风比例 [-] / Secondary to primary ratio
    DL_RBD_TER_RATIO: LREAL := 0.25;    // 三次风相对一次风比例 [-] / Tertiary to primary ratio
    DL_RBD_O2_K     : LREAL := 4.0;     // 氧量偏差到一次风增益 [%/1%] / Oxygen to air gain
    DL_RBD_FAN_MAX  : LREAL := 100.0;   // 风机给定上限 [%] / Fan command ceiling
    DL_RBD_PURGE_SP : LREAL := 80.0;    // 吹扫阀位给定 [%] / Purge valve command
    DL_RBD_T_PURGE  : TIME := T#180S;   // 吹扫相超时 [s] / Purge phase timeout
    DL_RBD_T_AIR    : TIME := T#300S;   // 送风相超时 [s] / Air admission timeout
    DL_RBD_T_TRIM   : TIME := T#300S;   // 修正相驻留 [s] / Trim dwell
    DL_RBD_ZERO     : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonPurge(IN := (_ePhase = E_DL_RbdDraftPhase.eRbdPurge) AND (NOT _bFault), PT := DL_RBD_T_PURGE);
tonAir(IN := (_ePhase = E_DL_RbdDraftPhase.eRbdAir) AND (NOT _bFault), PT := DL_RBD_T_AIR);
tonTrim(IN := (_ePhase = E_DL_RbdDraftPhase.eRbdTrim) AND (NOT _bFault), PT := DL_RBD_T_TRIM);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存 + 迁相位 + 清三段风给定） ---*)
IF NOT _bInit THEN
    _bInit  := TRUE;
    _ePhase := E_DL_RbdDraftPhase.eRbdIdle;
    _uCode  := 9780;
    _bFault := FALSE;
    _fPri   := 0.0;
    _fSec   := 0.0;
    _fTer   := 0.0;
    _fPurge := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_RbdDraftPhase.eRbdIdle;
    _bFault := FALSE;
    _uCode  := 9780;
    _fPri   := 0.0;
    _fSec   := 0.0;
    _fTer   := 0.0;
    _fPurge := 0.0;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fO2Outlet <> fO2Outlet) OR ((fO2Outlet - fO2Outlet) <> (fO2Outlet - fO2Outlet)) THEN _bFin := FALSE; END_IF
IF (fFurnaceDraft <> fFurnaceDraft) OR ((fFurnaceDraft - fFurnaceDraft) <> (fFurnaceDraft - fFurnaceDraft)) THEN _bFin := FALSE; END_IF
IF (fLiquorPress <> fLiquorPress) OR ((fLiquorPress - fLiquorPress) <> (fLiquorPress - fLiquorPress)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：氧量、负压、喷枪压力必须落量程 ---*)
_bDom := TRUE;
IF (fO2Outlet < DL_RBD_ZERO) OR (fO2Outlet > DL_RBD_O2_MAX * 2.0) THEN _bDom := FALSE; END_IF
IF (fFurnaceDraft < DL_RBD_DR_MIN) OR (fFurnaceDraft > DL_RBD_DR_MAX) THEN _bDom := FALSE; END_IF
IF (fLiquorPress < DL_RBD_ZERO) OR (fLiquorPress > DL_RBD_P_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜意图计算：三段风配比与吹扫阀位（全部算完再裁决，R22） ---*)
_fPri := DL_RBD_PRI_BASE + DL_RBD_O2_K * (DL_RBD_O2_SP - fO2Outlet);
_fPri := LIMIT(DL_RBD_ZERO, _fPri, DL_RBD_FAN_MAX);
_fSec := LIMIT(DL_RBD_ZERO, _fPri * DL_RBD_SEC_RATIO, DL_RBD_FAN_MAX);
_fTer := LIMIT(DL_RBD_ZERO, _fPri * DL_RBD_TER_RATIO, DL_RBD_FAN_MAX);
_fPurge := DL_RBD_PURGE_SP;

(*--- 段 7｜成因复核：成因各自独立码位（R190） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9781;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9782;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF
IF (fFurnaceDraft > DL_RBD_DR_TRIP) AND (NOT _bFault) THEN
    _uCode  := 9786;                                        // 故障级：炉膛正压
    _bFault := TRUE;
END_IF
IF (fO2Outlet < DL_RBD_O2_MIN) AND (NOT _bFault) THEN
    _uCode  := 9787;                                        // 故障级：还原性过强
    _bFault := TRUE;
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_RbdDraftPhase.eRbdIdle :
        _fPri   := DL_RBD_ZERO;
        _fSec   := DL_RBD_ZERO;
        _fTer   := DL_RBD_ZERO;
        _fPurge := DL_RBD_ZERO;
        IF bEnable AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_RbdDraftPhase.eRbdPurge;
        END_IF
    E_DL_RbdDraftPhase.eRbdPurge :
        (* 喷枪吹扫相：只开吹扫阀，三段风保持零，喷枪投入前必须吹通 *)
        _fPri   := DL_RBD_ZERO;
        _fSec   := DL_RBD_ZERO;
        _fTer   := DL_RBD_ZERO;
        _fPurge := DL_RBD_PURGE_SP;
        IF tonPurge.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_RbdDraftPhase.eRbdAir;
        END_IF
    E_DL_RbdDraftPhase.eRbdAir :
        (* 送风投用相：三段风按基准比例投入，吹扫阀关小 *)
        _fPurge := DL_RBD_PURGE_SP * 0.20;
        IF (fO2Outlet >= DL_RBD_O2_MIN) AND (fO2Outlet <= DL_RBD_O2_MAX) THEN
            _ePhase := E_DL_RbdDraftPhase.eRbdTrim;
        END_IF
        IF tonAir.Q AND (NOT _bFault) THEN
            _uCode  := 9784;                                // 故障级：送风相超时
            _bFault := TRUE;
        END_IF
    E_DL_RbdDraftPhase.eRbdTrim :
        (* 配比修正相：按氧量偏差持续修正一次风，驻留到才判稳定 *)
        _fPurge := DL_RBD_PURGE_SP * 0.20;
        IF tonTrim.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_RbdDraftPhase.eRbdDone;
        END_IF
        IF tonTrim.Q AND (NOT _bFault) AND (fFurnaceDraft > DL_RBD_DR_TRIP) THEN
            _uCode  := 9785;                                // 故障级：配比修正超时
            _bFault := TRUE;
        END_IF
    E_DL_RbdDraftPhase.eRbdDone :
        _fPurge   := DL_RBD_ZERO;
        _bDoneRpt := TRUE;                                  // 内部单拍置位
        _uCode    := 9780;                                  // 信息级：送风配比稳定
        _ePhase   := E_DL_RbdDraftPhase.eRbdIdle;
    E_DL_RbdDraftPhase.eRbdFault :
        _fPri   := DL_RBD_ZERO;                             // 故障相三段风归零
        _fSec   := DL_RBD_ZERO;
        _fTer   := DL_RBD_ZERO;
        _fPurge := DL_RBD_PURGE_SP;                         // 故障相保持吹扫，防喷枪结焦
ELSE
    _uCode  := 9789;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_RbdDraftPhase.eRbdFault;
END_CASE

(*--- 段 9｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_RbdDraftPhase.eRbdFault) THEN
    _ePhase := E_DL_RbdDraftPhase.eRbdFault;
END_IF

(*--- 段 10｜出口统一裁决：故障分支全部出口改写安全值（R19/R23，数组逐元素赋值） ---*)
_bOut := TRUE;
IF (_fPri <> _fPri) OR ((_fPri - _fPri) <> (_fPri - _fPri)) THEN _bOut := FALSE; END_IF
IF (_fSec <> _fSec) OR ((_fSec - _fSec) <> (_fSec - _fSec)) THEN _bOut := FALSE; END_IF
IF (_fTer <> _fTer) OR ((_fTer - _fTer) <> (_fTer - _fTer)) THEN _bOut := FALSE; END_IF
IF (_fPurge <> _fPurge) OR ((_fPurge - _fPurge) <> (_fPurge - _fPurge)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9788;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    afFdFanOut[0]   := 0.0;                        // 故障安全值：一次风归零 [%]
    afFdFanOut[1]   := 0.0;                        // 故障安全值：二次风归零 [%]
    afFdFanOut[2]   := 0.0;                        // 故障安全值：三次风归零 [%]
    fNozzlePurgeOut := 0.0;                        // 故障安全值：关吹扫阀 [%]
    eState          := E_DL_RbdDraftPhase.eRbdFault;
    bFault          := TRUE;
ELSE
    afFdFanOut[0]   := LIMIT(DL_RBD_ZERO, _fPri, DL_RBD_FAN_MAX);
    afFdFanOut[1]   := LIMIT(DL_RBD_ZERO, _fSec, DL_RBD_FAN_MAX);
    afFdFanOut[2]   := LIMIT(DL_RBD_ZERO, _fTer, DL_RBD_FAN_MAX);
    fNozzlePurgeOut := LIMIT(DL_RBD_ZERO, _fPurge, DL_RBD_FAN_MAX);
    eState          := _ePhase;
    bFault          := FALSE;
END_IF;
END_FUNCTION_BLOCK
