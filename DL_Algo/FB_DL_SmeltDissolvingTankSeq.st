(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SmeltDissolvingTankSeq
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 熔融物溶解槽注水 - 爆鸣防护 - 搅拌时序。六相闭环：
 *                         空闲 -> 通风置换 -> 小流量预润湿 -> 主注水 -> 搅拌均化 / 故障。
 *                         出口 fWaterValveOut 为注水阀位百分比，bExplosionLatch 为爆鸣防护锁存。
 *                         工艺背景：熔融物（约 900 degC）遇水瞬间汽化，体积膨胀数百倍，是
 *                         碱回收车间最典型的爆炸成因。防护靠三条：① 注水前必须通风置换并
 *                         检测可燃气体；② 必须小流量预润湿建立蒸汽膜，禁止大流量直冲；
 *                         ③ 槽内温度与气体检测任一越限立即锁存关阀，且锁存必须人工复位。
 * 入参表 (Inputs)       : fTankLevel 槽内液位 [%] ｜ fSmeltTemp 熔融物温度 [degC]
 *                         fGasDetect 可燃气体检测 [%LEL] ｜ bStart 启动 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : fWaterValveOut 注水阀位 [%] ｜ bExplosionLatch 爆鸣防护锁存 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9700 ~ 9709，本件专属)：
 *                         9700 信息级 溶解完成（eSdtDone 相置位）
 *                         9701 故障级 入参非有限（NaN / ±Inf）
 *                         9702 故障级 组态域越界（液位 / 温度 / 气体超量程）
 *                         9703 故障级 通风置换相超时（120 s）
 *                         9705 故障级 主注水相超时（600 s）
 *                         9706 故障级 可燃气体超限（> 10 %LEL）
 *                         9707 故障级 熔融物温度低于 200 degC（已凝固，注水无意义）
 *                         9708 故障级 出口量非有限
 *                         9709 故障级 非法相枚举
 *                         复位沿作用域：清爆鸣锁存与故障锁存 + 迁空闲相 + 清注水阀位（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F4 族 35/40
 *============================================================================*)
TYPE E_DL_SdtDissolvePhase :
(
    eSdtIdle   := 0,    // 空闲 / Idle
    eSdtVent   := 1,    // 通风置换 / Ventilation purge
    eSdtWet    := 2,    // 小流量预润湿 / Low flow pre-wetting
    eSdtFill   := 3,    // 主注水 / Main water fill
    eSdtStir   := 4,    // 搅拌均化 / Agitation
    eSdtDone   := 5,    // 完成单拍 / Completed pulse phase
    eSdtFault  := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_SmeltDissolvingTankSeq
VAR_INPUT
    fTankLevel  : LREAL;   // 槽内液位 [%] / Tank level [percent]
    fSmeltTemp  : LREAL;   // 熔融物温度 [degC] / Smelt temperature [degC]
    fGasDetect  : LREAL;   // 可燃气体检测 [%LEL] / Combustible gas reading [percent LEL]
    bStart      : BOOL;    // 启动命令 [-] / Start command
    bReset      : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    fWaterValveOut  : LREAL;                // 注水阀位给定 [%] / Water valve command [percent]
    bExplosionLatch : BOOL;                 // 爆鸣防护锁存 [-]/ Explosion protection latch
    eState          : E_DL_SdtDissolvePhase; // 当前相 [-]/ Current phase
    bFault          : BOOL;                 // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_SdtDissolvePhase := E_DL_SdtDissolvePhase.eSdtIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9700;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bExplL   : BOOL := FALSE;      // 爆鸣防护锁存位 [-] / Explosion latch
    _fValve   : LREAL := 0.0;       // 阀位意图 [%] / Valve command intent [percent]
    _bDoneRpt : BOOL := FALSE;      // 完成单拍内部位 [-] / Internal done pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonVent   : TON;                // 通风相驻留计时器 / Ventilation dwell timer
    tonWet    : TON;                // 预润湿相驻留计时器 / Pre-wetting dwell timer
    tonFill   : TON;                // 主注水相驻留计时器 / Fill phase dwell timer
END_VAR
VAR CONSTANT
    DL_SDT_LV_FULL   : LREAL := 70.0;   // 注水到位液位 [%] / Fill complete level
    DL_SDT_LV_MAX    : LREAL := 100.0;  // 液位量程上限 [%] / Level range ceiling
    DL_SDT_T_SOLID   : LREAL := 200.0;  // 熔融物有效温度下限 [degC] / Smelt temperature floor
    DL_SDT_T_MAX     : LREAL := 1200.0; // 熔融物温度上限 [degC] / Smelt temperature ceiling
    DL_SDT_GAS_MAX   : LREAL := 10.0;   // 可燃气体报警上限 [%LEL] / Gas alarm ceiling
    DL_SDT_GAS_RANGE : LREAL := 100.0;  // 气体检测量程上限 [%LEL] / Gas range ceiling
    DL_SDT_V_WET     : LREAL := 8.0;    // 预润湿阀位 [%] / Pre-wetting valve command
    DL_SDT_V_MAIN    : LREAL := 45.0;   // 主注水阀位 [%] / Main fill valve command
    DL_SDT_V_MAX     : LREAL := 100.0;  // 阀位上限 [%] / Valve ceiling
    DL_SDT_T_VENT    : TIME := T#120S;  // 通风相驻留 [s] / Ventilation dwell
    DL_SDT_T_WET     : TIME := T#300S;  // 预润湿相驻留 [s] / Pre-wetting dwell
    DL_SDT_T_FILL    : TIME := T#600S;  // 主注水相超时 [s] / Fill phase timeout
    DL_SDT_ZERO      : LREAL := 0.0;    // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonVent(IN := (_ePhase = E_DL_SdtDissolvePhase.eSdtVent) AND (NOT _bFault), PT := DL_SDT_T_VENT);
tonWet(IN := (_ePhase = E_DL_SdtDissolvePhase.eSdtWet) AND (NOT _bFault), PT := DL_SDT_T_WET);
tonFill(IN := (_ePhase = E_DL_SdtDissolvePhase.eSdtFill) AND (NOT _bFault), PT := DL_SDT_T_FILL);

(*--- 段 3｜首扫初始化与复位沿（作用域：清双锁存 + 迁相位 + 清阀位） ---*)
IF NOT _bInit THEN
    _bInit  := TRUE;
    _ePhase := E_DL_SdtDissolvePhase.eSdtIdle;
    _uCode  := 9700;
    _bFault := FALSE;
    _bExplL := FALSE;
    _fValve := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_SdtDissolvePhase.eSdtIdle;
    _bFault := FALSE;
    _bExplL := FALSE;
    _uCode  := 9700;
    _fValve := 0.0;
END_IF

(*--- 段 4｜入参非有限闸（R19 / R79） ---*)
_bFin := TRUE;
IF (fTankLevel <> fTankLevel) OR ((fTankLevel - fTankLevel) <> (fTankLevel - fTankLevel)) THEN _bFin := FALSE; END_IF
IF (fSmeltTemp <> fSmeltTemp) OR ((fSmeltTemp - fSmeltTemp) <> (fSmeltTemp - fSmeltTemp)) THEN _bFin := FALSE; END_IF
IF (fGasDetect <> fGasDetect) OR ((fGasDetect - fGasDetect) <> (fGasDetect - fGasDetect)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：液位、温度、气体必须落量程 ---*)
_bDom := TRUE;
IF (fTankLevel < DL_SDT_ZERO) OR (fTankLevel > DL_SDT_LV_MAX) THEN _bDom := FALSE; END_IF
IF (fSmeltTemp < DL_SDT_ZERO) OR (fSmeltTemp > DL_SDT_T_MAX) THEN _bDom := FALSE; END_IF
IF (fGasDetect < DL_SDT_ZERO) OR (fGasDetect > DL_SDT_GAS_RANGE) THEN _bDom := FALSE; END_IF

(*--- 段 6｜爆鸣防护判定（每拍重算，锁存另置，R190 成因各自独立码位） ---*)
IF (fGasDetect > DL_SDT_GAS_MAX) AND (NOT _bFault) THEN
    _bExplL := TRUE;                                        // 爆鸣防护锁存置位
    _uCode  := 9706;                                        // 故障级：可燃气体超限
    _bFault := TRUE;                                        // R45 配对置位
END_IF
IF (fSmeltTemp < DL_SDT_T_SOLID) AND (NOT _bFault) THEN
    _uCode  := 9707;                                        // 故障级：熔融物已凝固
    _bFault := TRUE;
END_IF
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9701;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9702;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF

(*--- 段 7｜状态机主体（CASE 内只写内部量，出口由段 9 统一映射） ---*)
CASE _ePhase OF
    E_DL_SdtDissolvePhase.eSdtIdle :
        _fValve := DL_SDT_ZERO;
        IF bStart AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_SdtDissolvePhase.eSdtVent;
        END_IF
    E_DL_SdtDissolvePhase.eSdtVent :
        (* 通风置换相：绝不注水，置换到气体检测合格且驻留到才进预润湿 *)
        _fValve := DL_SDT_ZERO;
        IF tonVent.Q AND (NOT _bFault) AND (fGasDetect <= DL_SDT_GAS_MAX) THEN
            _ePhase := E_DL_SdtDissolvePhase.eSdtWet;
        END_IF
        IF tonVent.Q AND (NOT _bFault) AND (fGasDetect > DL_SDT_GAS_MAX) THEN
            _uCode  := 9703;                                // 故障级：通风置换未达标
            _bFault := TRUE;
        END_IF
    E_DL_SdtDissolvePhase.eSdtWet :
        (* 预润湿相：小流量建立蒸汽膜，禁止大流量直冲 *)
        _fValve := DL_SDT_V_WET;
        IF tonWet.Q AND (NOT _bFault) THEN
            _ePhase := E_DL_SdtDissolvePhase.eSdtFill;
        END_IF
    E_DL_SdtDissolvePhase.eSdtFill :
        (* 主注水相：阀位提高到主注水值，液位到位即转搅拌 *)
        _fValve := DL_SDT_V_MAIN;
        IF fTankLevel >= DL_SDT_LV_FULL THEN
            _ePhase := E_DL_SdtDissolvePhase.eSdtStir;
        END_IF
        IF tonFill.Q AND (NOT _bFault) THEN
            _uCode  := 9705;                                // 故障级：主注水相超时
            _bFault := TRUE;
        END_IF
    E_DL_SdtDissolvePhase.eSdtStir :
        (* 搅拌均化相：停注水，均化由搅拌器独立执行 *)
        _fValve := DL_SDT_ZERO;
        _ePhase := E_DL_SdtDissolvePhase.eSdtDone;
    E_DL_SdtDissolvePhase.eSdtDone :
        _fValve   := DL_SDT_ZERO;
        _bDoneRpt := TRUE;                                  // 内部单拍置位
        _uCode    := 9700;                                  // 信息级：溶解完成
        _ePhase   := E_DL_SdtDissolvePhase.eSdtIdle;
    E_DL_SdtDissolvePhase.eSdtFault :
        _fValve := DL_SDT_ZERO;                             // 故障相强制关阀
ELSE
    _uCode  := 9709;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_SdtDissolvePhase.eSdtFault;
END_CASE

(*--- 段 8｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_SdtDissolvePhase.eSdtFault) THEN
    _ePhase := E_DL_SdtDissolvePhase.eSdtFault;
END_IF

(*--- 段 9｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fValve <> _fValve) OR ((_fValve - _fValve) <> (_fValve - _fValve)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9708;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    fWaterValveOut  := 0.0;                          // 故障安全值：全关注水 [%]
    bExplosionLatch := _bExplL;                      // 爆鸣防护事实对外回放
    eState          := E_DL_SdtDissolvePhase.eSdtFault;
    bFault          := TRUE;
ELSE
    fWaterValveOut  := LIMIT(DL_SDT_ZERO, _fValve, DL_SDT_V_MAX);
    bExplosionLatch := _bExplL;
    eState          := _ePhase;
    bFault          := FALSE;
END_IF;
END_FUNCTION_BLOCK
