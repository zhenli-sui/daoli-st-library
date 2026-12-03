(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NitricTailGasScrSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C4
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 尾气 SCR 脱硝喷氨 - 吹扫 - 温窗联锁状态机。八相闭环：
 *                         空闲 -> 吹扫 -> 升温 -> 喷氨 -> 调节 -> 稳定 -> 完成 / 故障。
 *                         出口 fNh3ValveOut 为喷氨阀位百分比，bScrPermit 为 SCR 投用许可位。
 *                         工艺背景：SCR 催化剂活性窗口约 300 ~ 420 degC，低于 150 degC 时
 *                         喷入的氨会与 SO3 生成硫酸氢铵（ABS），在 150 ~ 230 degC 呈黏稠
 *                         液态糊死催化剂孔道，且不可逆；高于 420 degC 则催化剂烧结。故
 *                         温窗必须全程联锁：窗内才许喷氨，出窗立即关阀并锁存。喷氨前必须
 *                         先吹扫管路（残氨在停运期结晶堵塞喷枪），故吹扫单独成相。
 * 入参表 (Inputs)       : fNoxOut 出口 NOx [ppm] ｜ fFlueTemp 烟气温度 [degC]
 *                         fNh3Press 氨气母管压力 [bar] ｜ bEnable 使能 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : fNh3ValveOut 喷氨阀位 [%] ｜ bScrPermit SCR 投用许可 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9160 ~ 9179，本件专属)：
 *                         9160 信息级 SCR 投用许可给出（eNtsDone 相置位）
 *                         9161 故障级 入参非有限（NaN / ±Inf）
 *                         9162 故障级 组态域越界（NOx / 温度 / 压力超量程）
 *                         9164 故障级 升温相超时（1800 s）
 *                         9165 故障级 喷氨相超时（600 s）
 *                         9166 故障级 调节相超时（600 s）
 *                         9167 故障级 稳定相超时（300 s）
 *                         9168 故障级 烟气温度低于 150 degC（ABS 生成区）
 *                         9169 故障级 烟气温度高于 420 degC（催化剂烧结）
 *                         9170 故障级 氨气母管压力低于 2.0 bar（喷氨不足）
 *                         9171 故障级 出口 NOx 高于 200 ppm（排放超标）
 *                         9172 故障级 出口量非有限
 *                         9173 故障级 非法相枚举
 *                         复位沿作用域：清锁存与许可位 + 迁空闲相 + 清喷氨阀位（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F1 族 8/10
 *============================================================================*)
TYPE E_DL_NtsScrPhase :
(
    eNtsIdle     := 0,    // 空闲 / Idle
    eNtsPurge    := 1,    // 管路吹扫 / Line purge
    eNtsWarm     := 2,    // 升温至活性窗 / Heat-up to activity window
    eNtsDose     := 3,    // 喷氨 / Ammonia dosing
    eNtsRegulate := 4,    // 闭环调节 / Closed loop regulation
    eNtsStable   := 5,    // 稳定确认 / Stabilisation confirmation
    eNtsDone     := 6,    // 完成单拍 / Completed pulse phase
    eNtsFault    := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_NitricTailGasScrSeq
VAR_INPUT
    fNoxOut   : LREAL;   // 出口 NOx 浓度 [ppm] / Outlet NOx concentration [ppm]
    fFlueTemp : LREAL;   // 烟气温度 [degC] / Flue gas temperature [degC]
    fNh3Press : LREAL;   // 氨气母管压力 [bar] / Ammonia header pressure [bar]
    bEnable   : BOOL;    // 使能 [-] / Enable
    bReset    : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    fNh3ValveOut : LREAL;           // 喷氨阀位给定 [%] / Ammonia valve command [percent]
    bScrPermit   : BOOL;            // SCR 投用许可 [-]/ SCR operation permit
    eState       : E_DL_NtsScrPhase; // 当前相 [-]/ Current phase
    bFault       : BOOL;            // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_NtsScrPhase := E_DL_NtsScrPhase.eNtsIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9160;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bPermL   : BOOL := FALSE;      // 投用许可锁存位 [-] / Operation permit latch
    _fValve   : LREAL := 0.0;       // 阀位意图 [%] / Valve command intent [percent]
    _fErr     : LREAL := 0.0;       // NOx 偏差 [ppm] / NOx deviation [ppm]
    _bInWin   : BOOL := FALSE;      // 温度在活性窗内 [-] / Temperature inside window
    _bDoneRpt : BOOL := FALSE;      // 完成单拍内部位 [-] / Internal done pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonPurge  : TON;                // 吹扫相驻留计时器 / Purge dwell timer
    tonWarm   : TON;                // 升温相驻留计时器 / Heat-up dwell timer
    tonDose   : TON;                // 喷氨相驻留计时器 / Dosing dwell timer
    tonReg    : TON;                // 调节相驻留计时器 / Regulation dwell timer
    tonStable : TON;                // 稳定相驻留计时器 / Stabilisation dwell timer
END_VAR
VAR CONSTANT
    DL_NTS_T_LO      : LREAL := 150.0;   // 活性窗下限 [degC] / Activity window floor
    DL_NTS_T_HI      : LREAL := 420.0;   // 活性窗上限 [degC] / Activity window ceiling
    DL_NTS_T_MIN     : LREAL := 0.0;     // 温度量程下限 [degC] / Temperature range floor
    DL_NTS_T_MAXR    : LREAL := 600.0;   // 温度量程上限 [degC] / Temperature range ceiling
    DL_NTS_NOX_SP    : LREAL := 100.0;   // NOx 目标 [ppm] / NOx setpoint [ppm]
    DL_NTS_NOX_MAX   : LREAL := 200.0;   // NOx 排放上限 [ppm] / NOx emission ceiling
    DL_NTS_NOX_RANGE : LREAL := 2000.0;  // NOx 量程上限 [ppm] / NOx range ceiling
    DL_NTS_P_MIN     : LREAL := 2.0;     // 氨压力下限 [bar] / Ammonia pressure floor
    DL_NTS_P_MAX     : LREAL := 10.0;    // 氨压力量程上限 [bar] / Ammonia pressure ceiling
    DL_NTS_VALVE_K   : LREAL := 0.50;    // NOx 偏差到阀位增益 [%/ppm] / Deviation to valve gain
    DL_NTS_VALVE_MAX : LREAL := 100.0;   // 阀位上限 [%] / Valve ceiling
    DL_NTS_VALVE_PRG : LREAL := 25.0;    // 吹扫阀位给定 [%] / Purge valve command
    DL_NTS_T_PURGE   : TIME := T#300S;   // 吹扫相超时 [s] / Purge phase timeout
    DL_NTS_T_WARM    : TIME := T#1800S;  // 升温相超时 [s] / Heat-up phase timeout
    DL_NTS_T_DOSE    : TIME := T#600S;   // 喷氨相超时 [s] / Dosing phase timeout
    DL_NTS_T_REG     : TIME := T#600S;   // 调节相超时 [s] / Regulation phase timeout
    DL_NTS_T_STABLE  : TIME := T#300S;   // 稳定相驻留 [s] / Stabilisation dwell
    DL_NTS_ZERO      : LREAL := 0.0;     // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonPurge(IN := (_ePhase = E_DL_NtsScrPhase.eNtsPurge) AND (NOT _bFault), PT := DL_NTS_T_PURGE);
tonWarm(IN := (_ePhase = E_DL_NtsScrPhase.eNtsWarm) AND (NOT _bFault), PT := DL_NTS_T_WARM);
tonDose(IN := (_ePhase = E_DL_NtsScrPhase.eNtsDose) AND (NOT _bFault), PT := DL_NTS_T_DOSE);
tonReg(IN := (_ePhase = E_DL_NtsScrPhase.eNtsRegulate) AND (NOT _bFault), PT := DL_NTS_T_REG);
tonStable(IN := (_ePhase = E_DL_NtsScrPhase.eNtsStable) AND (NOT _bFault), PT := DL_NTS_T_STABLE);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存与许可位 + 迁相位 + 清阀位） ---*)
IF NOT _bInit THEN
    _bInit  := TRUE;
    _ePhase := E_DL_NtsScrPhase.eNtsIdle;
    _uCode  := 9160;
    _bFault := FALSE;
    _bPermL := FALSE;
    _fValve := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_NtsScrPhase.eNtsIdle;
    _bFault := FALSE;
    _bPermL := FALSE;
    _uCode  := 9160;
    _fValve := 0.0;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fNoxOut <> fNoxOut) OR ((fNoxOut - fNoxOut) <> (fNoxOut - fNoxOut)) THEN _bFin := FALSE; END_IF
IF (fFlueTemp <> fFlueTemp) OR ((fFlueTemp - fFlueTemp) <> (fFlueTemp - fFlueTemp)) THEN _bFin := FALSE; END_IF
IF (fNh3Press <> fNh3Press) OR ((fNh3Press - fNh3Press) <> (fNh3Press - fNh3Press)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：NOx、温度、氨压力必须落量程 ---*)
_bDom := TRUE;
IF (fNoxOut < DL_NTS_ZERO) OR (fNoxOut > DL_NTS_NOX_RANGE) THEN _bDom := FALSE; END_IF
IF (fFlueTemp < DL_NTS_T_MIN) OR (fFlueTemp > DL_NTS_T_MAXR) THEN _bDom := FALSE; END_IF
IF (fNh3Press < DL_NTS_ZERO) OR (fNh3Press > DL_NTS_P_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜意图计算：温窗判定、NOx 偏差与阀位（全部算完再裁决，R22） ---*)
_bInWin := (fFlueTemp >= DL_NTS_T_LO) AND (fFlueTemp <= DL_NTS_T_HI);
_fErr   := fNoxOut - DL_NTS_NOX_SP;
_fValve := _fErr * DL_NTS_VALVE_K;
IF _fValve < DL_NTS_ZERO THEN _fValve := DL_NTS_ZERO; END_IF
IF _fValve > DL_NTS_VALVE_MAX THEN _fValve := DL_NTS_VALVE_MAX; END_IF

(*--- 段 7｜成因复核：五成因各自独立码位（R190） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9161;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9162;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF
IF (fFlueTemp < DL_NTS_T_LO) AND (NOT _bFault) THEN
    _uCode  := 9168;                                        // 故障级：低于活性窗（ABS 区）
    _bFault := TRUE;
END_IF
IF (fFlueTemp > DL_NTS_T_HI) AND (NOT _bFault) THEN
    _uCode  := 9169;                                        // 故障级：高于活性窗（烧结）
    _bFault := TRUE;
END_IF
IF (fNh3Press < DL_NTS_P_MIN) AND (NOT _bFault) THEN
    _uCode  := 9170;                                        // 故障级：氨压不足
    _bFault := TRUE;
END_IF
IF (fNoxOut > DL_NTS_NOX_MAX) AND (NOT _bFault) AND (_ePhase = E_DL_NtsScrPhase.eNtsRegulate) THEN
    _uCode  := 9171;                                        // 故障级：排放超标
    _bFault := TRUE;
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_NtsScrPhase.eNtsIdle :
        _fValve := DL_NTS_ZERO;
        IF bEnable AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_NtsScrPhase.eNtsPurge;
        END_IF
    E_DL_NtsScrPhase.eNtsPurge :
        (* 吹扫相：小开度吹通喷枪，绝不多喷氨 *)
        _fValve := DL_NTS_VALVE_PRG;
        IF tonPurge.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_NtsScrPhase.eNtsWarm;
        END_IF
    E_DL_NtsScrPhase.eNtsWarm :
        (* 升温相：温度进入活性窗才允许喷氨（入窗是喷氨的唯一许可） *)
        _fValve := DL_NTS_ZERO;
        IF _bInWin THEN
            _ePhase := E_DL_NtsScrPhase.eNtsDose;
        END_IF
        IF tonWarm.Q AND (NOT _bFault) THEN
            _uCode  := 9164;                                // 故障级：升温相超时
            _bFault := TRUE;
        END_IF
    E_DL_NtsScrPhase.eNtsDose :
        (* 喷氨相：开环喷氨到 NOx 进入目标带 *)
        IF fNoxOut <= DL_NTS_NOX_SP * 1.20 THEN
            _ePhase := E_DL_NtsScrPhase.eNtsRegulate;
        END_IF
        IF tonDose.Q AND (NOT _bFault) THEN
            _uCode  := 9165;                                // 故障级：喷氨相超时
            _bFault := TRUE;
        END_IF
    E_DL_NtsScrPhase.eNtsRegulate :
        (* 调节相：闭环比例调节，NOx 进入目标带即转稳定确认 *)
        IF ABS(_fErr) <= DL_NTS_NOX_SP * 0.20 THEN
            _ePhase := E_DL_NtsScrPhase.eNtsStable;
        END_IF
        IF tonReg.Q AND (NOT _bFault) THEN
            _uCode  := 9166;                                // 故障级：调节相超时
            _bFault := TRUE;
        END_IF
    E_DL_NtsScrPhase.eNtsStable :
        (* 稳定相：偏差持续在带内并驻留到才给投用许可 *)
        IF tonStable.Q AND (NOT _bFault) AND (ABS(_fErr) <= DL_NTS_NOX_SP * 0.20) THEN
            _bPermL := TRUE;                                // 许可锁存置位
            _ePhase := E_DL_NtsScrPhase.eNtsDone;
        END_IF
        IF tonStable.Q AND (NOT _bFault) AND (ABS(_fErr) > DL_NTS_NOX_SP * 0.20) THEN
            _uCode  := 9167;                                // 故障级：稳定相超时
            _bFault := TRUE;
        END_IF
    E_DL_NtsScrPhase.eNtsDone :
        _bPermL   := TRUE;
        _bDoneRpt := TRUE;                                  // 内部单拍置位
        _uCode    := 9160;                                  // 信息级：许可给出
        _ePhase   := E_DL_NtsScrPhase.eNtsIdle;
    E_DL_NtsScrPhase.eNtsFault :
        _fValve := DL_NTS_ZERO;                             // 故障相关喷氨阀
ELSE
    _uCode  := 9173;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_NtsScrPhase.eNtsFault;
END_CASE

(*--- 段 9｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_NtsScrPhase.eNtsFault) THEN
    _ePhase := E_DL_NtsScrPhase.eNtsFault;
END_IF

(*--- 段 10｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fValve <> _fValve) OR ((_fValve - _fValve) <> (_fValve - _fValve)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9172;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    fNh3ValveOut := 0.0;                      // 故障安全值：全关喷氨阀 [%]
    bScrPermit   := FALSE;                    // 故障安全值：撤投用许可
    eState       := E_DL_NtsScrPhase.eNtsFault;
    bFault       := TRUE;
ELSE
    fNh3ValveOut := LIMIT(DL_NTS_ZERO, _fValve, DL_NTS_VALVE_MAX);
    bScrPermit   := _bPermL AND _bInWin;      // 许可与温窗同源，出窗即失效
    eState       := _ePhase;
    bFault       := FALSE;
END_IF;
END_FUNCTION_BLOCK
