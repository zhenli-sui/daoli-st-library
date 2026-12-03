(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TanDrumDoseSeq
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 转鼓分段加料（水 - 酸 - 鞣剂 - 提碱）时序与液比联锁。七相闭环：
 *                         空闲 -> 注水 -> 加酸 -> 加鞣剂 -> 提碱 -> 完成 / 故障。
 *                         出口 fPumpCmd 为加料泵变频给定百分比，bDoseDone 为分段加料完成锁存。
 *                         工艺背景：转鼓加料顺序不能颠倒——先注水建立液比，再加酸降 pH，
 *                         然后加鞣剂渗透，最后提碱固定。液比（水量占皮重百分比）过低会
 *                         造成机械作用过强、粒面损伤；过高则铬/栲胶被稀释、吸收不完全。
 *                         酸与碱绝不能同拍投加，否则在鼓内中和放热并局部过酸。
 * 入参表 (Inputs)       : bStart 启动 [-] ｜ fLiquorRatio 液比 [%] ｜ fPhAct 浴液 pH [-]
 *                         bReset 复位沿 [-]
 * 出参表 (Outputs)      : bDoseDone 加料完成锁存 [-] ｜ fPumpCmd 加料泵给定 [%]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9880 ~ 9889，本件专属)：
 *                         9880 信息级 分段加料完成（eTddDone 相置位）
 *                         9881 故障级 入参非有限（NaN / ±Inf）
 *                         9882 故障级 组态域越界（液比 / pH 超量程）
 *                         9883 故障级 注水相超时（600 s）
 *                         9884 故障级 加酸相超时（300 s）
 *                         9886 故障级 液比超上限 250 %（液比联锁跳车）
 *                         9887 故障级 pH 低于 2.5（过酸，皮面酸肿）
 *                         9888 故障级 提碱相超时（300 s）
 *                         9889 故障级 非法相枚举
 *                         复位沿作用域：清锁存 + 迁空闲相 + 清泵给定与完成锁存（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F5 族 44/44
 *============================================================================*)
TYPE E_DL_TddDosePhase :
(
    eTddIdle   := 0,    // 空闲 / Idle
    eTddWater  := 1,    // 注水建立液比 / Water fill for liquor ratio
    eTddAcid   := 2,    // 加酸降 pH / Acid addition
    eTddTannin := 3,    // 加鞣剂 / Tannin addition
    eTddBase   := 4,    // 提碱固定 / Basification
    eTddDone   := 5,    // 完成单拍 / Completed pulse phase
    eTddFault  := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_TanDrumDoseSeq
VAR_INPUT
    bStart       : BOOL;    // 启动命令 [-] / Start command
    fLiquorRatio : LREAL;   // 液比（水量占皮重）[%] / Liquor ratio [percent]
    fPhAct       : LREAL;   // 浴液 pH [-] / Bath pH [-]
    bReset       : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    bDoseDone : BOOL;              // 加料完成锁存 [-]/ Dosing completed latch
    fPumpCmd  : LREAL;             // 加料泵给定 [%] / Dosing pump command [percent]
    eState    : E_DL_TddDosePhase; // 当前相 [-]/ Current phase
    bFault    : BOOL;              // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_TddDosePhase := E_DL_TddDosePhase.eTddIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9880;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bDoneL   : BOOL := FALSE;      // 完成锁存位 [-] / Completion latch
    _fPump    : LREAL := 0.0;       // 泵给定意图 [%] / Pump command intent [percent]
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonWater  : TON;                // 注水相驻留计时器 / Water fill dwell timer
    tonAcid   : TON;                // 加酸相驻留计时器 / Acid dwell timer
    tonTannin : TON;                // 加鞣剂相驻留计时器 / Tannin dwell timer
    tonBase   : TON;                // 提碱相驻留计时器 / Basification dwell timer
END_VAR
VAR CONSTANT
    DL_TDD_RATIO_MAX : LREAL := 250.0;   // 液比联锁上限 [%] / Liquor ratio interlock ceiling
    DL_TDD_RATIO_MIN : LREAL := 30.0;    // 液比下限 [%] / Liquor ratio floor
    DL_TDD_PH_MIN    : LREAL := 2.5;     // pH 过酸红线 [-] / Acid over-dose trip line
    DL_TDD_PH_MAX    : LREAL := 9.0;     // pH 量程上限 [-] / pH range ceiling
    DL_TDD_PH_ACID   : LREAL := 3.4;     // 加酸目标 pH [-] / Acid target pH
    DL_TDD_PH_BASE   : LREAL := 3.9;     // 提碱目标 pH [-] / Basification target pH
    DL_TDD_P_ACID    : LREAL := 40.0;    // 加酸泵给定 [%] / Acid pump command
    DL_TDD_P_TANNIN  : LREAL := 55.0;    // 加鞣剂泵给定 [%] / Tannin pump command
    DL_TDD_P_BASE    : LREAL := 30.0;    // 提碱泵给定 [%] / Base pump command
    DL_TDD_P_WATER   : LREAL := 80.0;    // 注水泵给定 [%] / Water pump command
    DL_TDD_P_MAX     : LREAL := 100.0;   // 泵给定上限 [%] / Pump command ceiling
    DL_TDD_T_WATER   : TIME := T#600S;   // 注水相超时 [s] / Water fill timeout
    DL_TDD_T_ACID    : TIME := T#300S;   // 加酸相超时 [s] / Acid phase timeout
    DL_TDD_T_TANNIN  : TIME := T#300S;   // 加鞣剂相超时 [s] / Tannin phase timeout
    DL_TDD_T_BASE    : TIME := T#300S;   // 提碱相超时 [s] / Basification timeout
    DL_TDD_ZERO      : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（本件完成为锁存量，非单拍位，无需预清） ---*)
_fPump := DL_TDD_ZERO;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonWater(IN := (_ePhase = E_DL_TddDosePhase.eTddWater) AND (NOT _bFault), PT := DL_TDD_T_WATER);
tonAcid(IN := (_ePhase = E_DL_TddDosePhase.eTddAcid) AND (NOT _bFault), PT := DL_TDD_T_ACID);
tonTannin(IN := (_ePhase = E_DL_TddDosePhase.eTddTannin) AND (NOT _bFault), PT := DL_TDD_T_TANNIN);
tonBase(IN := (_ePhase = E_DL_TddDosePhase.eTddBase) AND (NOT _bFault), PT := DL_TDD_T_BASE);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存 + 迁相位 + 清泵给定与完成锁存） ---*)
IF NOT _bInit THEN
    _bInit  := TRUE;
    _ePhase := E_DL_TddDosePhase.eTddIdle;
    _uCode  := 9880;
    _bFault := FALSE;
    _bDoneL := FALSE;
    _fPump  := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_TddDosePhase.eTddIdle;
    _bFault := FALSE;
    _bDoneL := FALSE;
    _uCode  := 9880;
    _fPump  := 0.0;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fLiquorRatio <> fLiquorRatio) OR ((fLiquorRatio - fLiquorRatio) <> (fLiquorRatio - fLiquorRatio)) THEN _bFin := FALSE; END_IF
IF (fPhAct <> fPhAct) OR ((fPhAct - fPhAct) <> (fPhAct - fPhAct)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：液比与 pH 必须落量程 ---*)
_bDom := TRUE;
IF (fLiquorRatio < DL_TDD_ZERO) OR (fLiquorRatio > DL_TDD_RATIO_MAX) THEN _bDom := FALSE; END_IF
IF (fPhAct < DL_TDD_ZERO) OR (fPhAct > DL_TDD_PH_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜液比联锁与成因复核（成因各自独立码位，R190） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9881;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9882;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF
IF (fLiquorRatio > DL_TDD_RATIO_MAX) AND (NOT _bFault) THEN
    _uCode  := 9886;                                        // 故障级：液比联锁跳车
    _bFault := TRUE;
END_IF
IF (fPhAct < DL_TDD_PH_MIN) AND (NOT _bFault) THEN
    _uCode  := 9887;                                        // 故障级：过酸
    _bFault := TRUE;
END_IF

(*--- 段 7｜状态机主体（CASE 内只写内部量，出口由段 9 统一映射） ---*)
CASE _ePhase OF
    E_DL_TddDosePhase.eTddIdle :
        _fPump := DL_TDD_ZERO;
        IF bStart AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_TddDosePhase.eTddWater;
        END_IF
    E_DL_TddDosePhase.eTddWater :
        (* 注水相：先建立液比，注水期间绝不加酸加碱 *)
        _fPump := DL_TDD_P_WATER;
        IF fLiquorRatio >= DL_TDD_RATIO_MIN THEN
            _ePhase := E_DL_TddDosePhase.eTddAcid;
        END_IF
        IF tonWater.Q AND (NOT _bFault) AND (fLiquorRatio < DL_TDD_RATIO_MIN) THEN
            _uCode  := 9883;                                // 故障级：注水相超时
            _bFault := TRUE;
        END_IF
    E_DL_TddDosePhase.eTddAcid :
        (* 加酸相：泵给定按 pH 与目标之差比例折减，达目标转加鞣剂 *)
        _fPump := DL_TDD_P_ACID * LIMIT(DL_TDD_ZERO, (fPhAct - DL_TDD_PH_ACID) * 2.0, 1.0);
        IF fPhAct <= DL_TDD_PH_ACID THEN
            _ePhase := E_DL_TddDosePhase.eTddTannin;
        END_IF
        IF tonAcid.Q AND (NOT _bFault) THEN
            _uCode  := 9884;                                // 故障级：加酸相超时
            _bFault := TRUE;
        END_IF
    E_DL_TddDosePhase.eTddTannin :
        (* 加鞣剂相：定量投加，期间 pH 不得继续下降 *)
        _fPump := DL_TDD_P_TANNIN;
        IF tonTannin.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_TddDosePhase.eTddBase;
        END_IF
    E_DL_TddDosePhase.eTddBase :
        (* 提碱相：pH 升到提碱目标才判完成，酸与碱绝不同拍投加 *)
        _fPump := DL_TDD_P_BASE;
        IF fPhAct >= DL_TDD_PH_BASE THEN
            _ePhase := E_DL_TddDosePhase.eTddDone;
        END_IF
        IF tonBase.Q AND (NOT _bFault) AND (fPhAct < DL_TDD_PH_BASE) THEN
            _uCode  := 9888;                                // 故障级：提碱相超时
            _bFault := TRUE;
        END_IF
    E_DL_TddDosePhase.eTddDone :
        _fPump  := DL_TDD_ZERO;
        _bDoneL := TRUE;                                    // 完成锁存置位（锁存量）
        _uCode  := 9880;                                    // 信息级：分段加料完成
        _ePhase := E_DL_TddDosePhase.eTddIdle;
    E_DL_TddDosePhase.eTddFault :
        _fPump := DL_TDD_ZERO;                              // 故障相停止加料
ELSE
    _uCode  := 9889;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_TddDosePhase.eTddFault;
END_CASE

(*--- 段 8｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_TddDosePhase.eTddFault) THEN
    _ePhase := E_DL_TddDosePhase.eTddFault;
END_IF

(*--- 段 9｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
fPumpCmd := 0.0;                                            // R19 闸前安全预置：泵给定先归零 [-]
IF (_fPump <> _fPump) OR ((_fPump - _fPump) <> (_fPump - _fPump)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9889;                                        // 故障级：出口量非有限（并入非法相码段）
    _bFault := TRUE;
END_IF
IF _bFault THEN
    bDoseDone := _bDoneL;                          // 已完成事实不被故障抹除
    fPumpCmd  := 0.0;                              // 故障安全值：停泵，酸碱均不投加 [%]
    eState    := E_DL_TddDosePhase.eTddFault;      // 故障安全相
    bFault    := TRUE;
ELSE
    bDoseDone := _bDoneL;
    fPumpCmd  := LIMIT(DL_TDD_ZERO, _fPump, DL_TDD_P_MAX);
    eState    := _ePhase;
    bFault    := FALSE;
END_IF;
END_FUNCTION_BLOCK
