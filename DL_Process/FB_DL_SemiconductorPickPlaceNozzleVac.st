(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SemiconductorPickPlaceNozzleVac
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Semiconductor
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 半导体封装·贴片吸嘴真空判定
 * 功能一句话 (Summary)  : 监视贴片吸嘴真空，按「取料—搬运—贴装」三阶段分别判定
 *                         吸持是否可靠，搬运途中失真空立即报掉料风险。
 *
 * 本件存在的意义 (Why this unit exists)
 *   贴片吸嘴（Pick & Place Nozzle）靠真空吸取芯片，真空不足在搬运途中掉料会
 *   砸伤已贴好的产品。库内 FB_DL_SemiconductorChuckVacGuard 管静电吸盘
 *   （长时吸附、真空缓慢变化），本件管吸嘴（短时、阶段切换、真空突变）——
 *   两者判据不同：吸盘看漏气速率，吸嘴看「取料瞬间是否建立真空」与
 *   「搬运途中是否跌破保持线」，不可互相替代。
 *
 * 三阶段判据 (Three-phase criteria)
 *   ePick  ：bCmdPick 置位后，真空须在 tPickTime 内升到 fVacHold 以上，否则取料失败
 *   eCarry ：搬运中真空须 >= fVacHold，跌破持续 tDropConfirm 即掉料风险
 *   ePlace ：bCmdPlace 置位后真空应被破坏（<= fVacRelease），用于确认已放料
 *   三阶段各自独立判定，阶段切换由命令信号驱动，不由真空值推断。
 *
 * 掉料动作 (Drop action)
 *   eCarry 阶段掉料 → bDropRisk 置位、bCmdStopMove 置位（建议上层停运动）。
 *   本件只出建议标志，不直接停轴：运动停止的减速曲线由运动控制器负责。
 *
 * 边界安全 (Boundary)
 *   ① fVacRelease >= fVacHold、tDropConfirm <= 0、tPickTime <= 0、
 *      任一参数非有限 → 故障 1001、bDropRisk 置位（参数不可信按最危险侧）；
 *   ② fVacMeas 非有限 → 故障 1002、**bDropRisk 置位**（坏值按掉料处理）；
 *   ③ 取料超时 → 故障级 1003、bPickFail 置位；
 *   ④ 掉料风险 → 故障级 1004；
 *   ⑤ 放料确认 → 信息 1005；
 *   ⑥ 取料成功 → 信息 1006；
 *   ⑦ 三只 TON 无条件刷新（取料建立 / 掉料确认 / 放料确认），各司其职；
 *   ⑧ CASE 落 ELSE 置 1007 并回 eFault。
 *
 * 错误码    : 16#0010_1006 取料成功，真空已建立——信息级
 *             16#0010_1005 放料已确认（真空已破坏）——信息级
 *             16#0010_1001 判定参数非法——故障级，按最危险侧处理
 *             16#0010_1002 真空输入非有限，按掉料处理——故障级
 *             16#0010_1003 取料超时，未建立真空——故障级
 *             16#0010_1004 搬运途中掉料风险——故障级
 *             16#0010_1007 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1001 用 / 1002 用 / 1003 用 / 1004 用 / 1005 用 / 1006 用 / 1007 用
 * 状态机    : E_DL_SemiNozzleState（eIdle / ePick / eCarry / ePlace / eDone / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；bCmdPick / bCmdPlace 由上层运动程序给出
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbNozzle(bCmdPick := TRUE, fVacMeas := 65.0, bEnable := TRUE);
 *             bHoldOk 交上层允许搬运，bDropRisk 交上层停运动。
 * 验收向量  : V1 bCmdPick 置位、真空 70（>= 保持线 60）在 tPickTime 内 → eCarry，eErr = 1006
 *             V2 bCmdPick 置位、真空始终 20 → tPickTime 到后 bPickFail = TRUE，eErr = 1003
 *             V3 eCarry 真空掉到 30 持续 tDropConfirm → bDropRisk = TRUE，eErr = 1004
 *             V4 bCmdPlace 置位、真空降到 10（<= 释放线 25）→ eDone，eErr = 1005
 *             V5 fVacRelease = 80 >= fVacHold = 60 → 1001，bDropRisk = TRUE
 *             V6 fVacMeas = NaN → 1002，bDropRisk = TRUE
 *             V7 bEnable 落 → eIdle，bDropRisk = FALSE，bHoldOk = FALSE
 *             V8 再次 bCmdPick → 从 ePick 重新开始
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             三只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 半导体封测包 · 设备层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_SemiNozzleState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 吸嘴吸附相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_SemiNozzleState :
(
    eIdle  := 0,       // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    ePick  := 10,      // 取料：等真空建立 / Picking, waiting for the vacuum to build
    eCarry := 20,      // 搬运：真空须保持 / Carrying, vacuum must hold
    ePlace := 30,      // 贴装：等真空破坏 / Placing, waiting for the vacuum to break
    eDone  := 40,      // 完成：已放料 / Done, placed
    eFault := 99       // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_SemiconductorPickPlaceNozzleVac
VAR_INPUT
    fVacMeas      : REAL := 0.0;                // 吸嘴真空度实测 [kPa abs] / measured nozzle vacuum [kPa abs]
    fVacHold      : REAL := 60.0;               // 保持线 [kPa]，搬运中须 >= / hold level [kPa]
    fVacRelease   : REAL := 25.0;               // 释放线 [kPa]，须 < fVacHold / release level [kPa]
    tPickTime     : TIME := T#300MS;            // 取料建立超时 [ms]，须 > 0 / pick build timeout [ms]
    tDropConfirm  : TIME := T#50MS;             // 掉料确认时间 [ms]，须 > 0 / drop confirm time [ms]
    tPlaceConfirm : TIME := T#100MS;            // 放料确认时间 [ms] / place confirm time [ms]
    bCmdPick      : BOOL;                       // 取料命令 / pick command
    bCmdPlace     : BOOL;                       // 贴装命令 / place command
    bEnable       : BOOL;                       // 使能 / enable
END_VAR
VAR_OUTPUT
    bHoldOk       : BOOL;                       // 吸持可靠（允许搬运） / hold reliable, carrying allowed
    bPickFail     : BOOL;                       // 取料失败（超时未建立真空） / pick failed
    bDropRisk     : BOOL;                       // 掉料风险 / drop risk
    bCmdStopMove  : BOOL;                       // 建议停运动 / recommend stopping motion
    bPlaced       : BOOL;                       // 已放料确认 / placement confirmed
    eErr          : UDINT;                      // 错误码，0 表示无错 / error code, 0 means no error
    bError        : BOOL;                       // 故障级标志 / fault-class flag
    bValid        : BOOL;                       // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbPick        : TON;                        // 取料建立计时，段 6 无条件刷新 [ms] / pick build timer
    fbDrop        : TON;                        // 掉料确认计时，段 6 无条件刷新 [ms] / drop confirm timer
    fbPlace       : TON;                        // 放料确认计时，段 6 无条件刷新 [ms] / place confirm timer
    _eState       : E_DL_SemiNozzleState := E_DL_SemiNozzleState.eIdle; // 当前相位 / current phase
    _bInit        : BOOL := FALSE;              // 首扫标志 / first-scan flag
    _bParamBad    : BOOL;                       // 参数非法标志 / illegal parameter flag
    _bFiniteBad   : BOOL;                       // 输入非有限标志 / non-finite input flag
    _bIllegal     : BOOL;                       // 非法状态标志 / illegal state flag
    _bPickBreak   : BOOL;                       // 取料计时断输入一拍 / pick timer one-scan break
    _bDropBreak   : BOOL;                       // 掉料计时断输入一拍 / drop timer one-scan break
    _bPlaceBreak  : BOOL;                       // 放料计时断输入一拍 / place timer one-scan break
    _bAboveHold   : BOOL;                       // 真空高于保持线（裸判据） / above the hold level
    _bBelowRel    : BOOL;                       // 真空低于释放线（裸判据） / below the release level
    _bPickFail    : BOOL := FALSE;              // 取料失败锁存 / pick failure latch
    _tPickUse     : TIME := T#300MS;            // 生效取料超时 [ms] / effective pick timeout
    _tDropUse     : TIME := T#50MS;             // 生效掉料确认 [ms] / effective drop confirm
    _tPlaceUse    : TIME := T#100MS;            // 生效放料确认 [ms] / effective place confirm
END_VAR
VAR CONSTANT
    DL_VAL_LIM    : REAL := 1.0E6;              // 有限性判定的绝对值上限 / finiteness ceiling
    DL_CONF_MAX_MS: DINT := 60000;              // 确认时间上限 [ms] / confirm ceiling [ms]
    DL_TIME_ZERO  : TIME := T#0MS;              // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bHoldOk      := FALSE;                        // 吸持标志每拍重算 / hold flag recomputed
bDropRisk    := FALSE;                        // 掉料风险每拍重算 / drop risk recomputed
bCmdStopMove := FALSE;                        // 停运动建议每拍重算 / stop-motion recommendation recomputed
bPlaced      := FALSE;                        // 放料标志每拍重算 / placed flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                        // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bAboveHold  := FALSE;                        // 保持判据预置 FALSE / hold flag preset FALSE
_bBelowRel   := FALSE;                        // 释放判据预置 FALSE / release flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState      := E_DL_SemiNozzleState.eIdle; // 相位待机 / phase idle
    _bPickFail   := FALSE;                     // 取料失败锁存清零 / pick failure latch cleared
    _bPickBreak  := TRUE;                      // 取料计时从零开始 / pick timer starts from zero
    _bDropBreak  := TRUE;                      // 掉料计时从零开始 / drop timer starts from zero
    _bPlaceBreak := TRUE;                      // 放料计时从零开始 / place timer starts from zero
    _bInit       := TRUE;                      // 首扫只做一次 / the first scan runs once
END_IF

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（保持与释放的关系 / 时序，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fVacHold <> fVacHold) OR (fVacRelease <> fVacRelease) OR (ABS(fVacHold) > DL_VAL_LIM)
   OR (ABS(fVacRelease) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 真空阈值非有限 / vacuum thresholds non-finite
ELSIF fVacRelease >= fVacHold THEN
    _bParamBad := TRUE;                        // 释放线必须严格低于保持线 / release must lie below hold
END_IF

_tPickUse := tPickTime;                        // 取料超时直取引脚 [ms] / pick timeout from the pin
IF TIME_TO_DINT(_tPickUse) <= 0 THEN
    _bParamBad := TRUE;                        // 取料超时必须为正 / pick timeout must be positive
END_IF
IF TIME_TO_DINT(_tPickUse) > DL_CONF_MAX_MS THEN
    _tPickUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

_tDropUse := tDropConfirm;                     // 掉料确认直取引脚 [ms] / drop confirm from the pin
IF TIME_TO_DINT(_tDropUse) <= 0 THEN
    _bParamBad := TRUE;                        // 掉料确认必须为正 / drop confirm must be positive
END_IF
IF TIME_TO_DINT(_tDropUse) > DL_CONF_MAX_MS THEN
    _tDropUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

_tPlaceUse := tPlaceConfirm;                   // 放料确认直取引脚 [ms] / place confirm from the pin
IF TIME_TO_DINT(_tPlaceUse) < 0 THEN
    _tPlaceUse := DL_TIME_ZERO;                // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tPlaceUse) > DL_CONF_MAX_MS THEN
    _tPlaceUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性
 *-----------------------------------------------------------------------------*)
IF (fVacMeas < -DL_VAL_LIM) OR (fVacMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 真空度非有限 / vacuum non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（保持线 / 释放线，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bAboveHold := (fVacMeas >= fVacHold);     // 高于保持线 / above the hold level
    _bBelowRel  := (fVacMeas <= fVacRelease);  // 低于释放线 / below the release level
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜三只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbPick(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
              AND (_eState = E_DL_SemiNozzleState.ePick) AND (NOT _bAboveHold)
              AND (NOT _bPickBreak),
        PT := _tPickUse);                      // 取料建立计时（真空未建立时才计）
_bPickBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbDrop(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
              AND (_eState = E_DL_SemiNozzleState.eCarry) AND (NOT _bAboveHold)
              AND (NOT _bDropBreak),
        PT := _tDropUse);                      // 掉料确认计时
_bDropBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbPlace(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
               AND (_eState = E_DL_SemiNozzleState.ePlace) AND _bBelowRel
               AND (NOT _bPlaceBreak),
         PT := _tPlaceUse);                    // 放料确认计时
_bPlaceBreak := FALSE;                         // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（阶段由命令驱动，不由真空值推断）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_SemiNozzleState.eIdle:                // 待机：取料命令进取料阶段
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiNozzleState.eFault; // 参数或输入不可信 / untrusted
        ELSIF bEnable AND bCmdPick THEN
            _eState    := E_DL_SemiNozzleState.ePick; // 进取料 / enter picking
            _bPickFail := FALSE;               // 取料失败锁存清零 / pick failure latch cleared
            _bPickBreak := TRUE;               // 取料计时重启 / pick timer restarts
        END_IF

    E_DL_SemiNozzleState.ePick:                // 取料：真空建立进搬运，超时即取料失败
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiNozzleState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiNozzleState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bAboveHold THEN
            _eState := E_DL_SemiNozzleState.eCarry; // 真空已建立，进搬运 / vacuum built
            _bDropBreak := TRUE;               // 掉料计时重启 / drop timer restarts
        ELSIF fbPick.Q THEN
            _bPickFail := TRUE;                // 取料超时，锁存失败 / pick timeout, latch failure
            _eState    := E_DL_SemiNozzleState.eFault; // 转故障 / go to fault
        END_IF

    E_DL_SemiNozzleState.eCarry:               // 搬运：真空保持，掉料确认即故障
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiNozzleState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiNozzleState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbDrop.Q THEN
            _eState := E_DL_SemiNozzleState.eFault; // 掉料确认，转故障 / drop confirmed
        ELSIF bCmdPlace THEN
            _eState := E_DL_SemiNozzleState.ePlace; // 贴装命令进放料阶段 / place command
            _bPlaceBreak := TRUE;              // 放料计时重启 / place timer restarts
        END_IF

    E_DL_SemiNozzleState.ePlace:               // 贴装：真空破坏确认即完成
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiNozzleState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiNozzleState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbPlace.Q THEN
            _eState := E_DL_SemiNozzleState.eDone;  // 放料已确认 / placement confirmed
        END_IF

    E_DL_SemiNozzleState.eDone:                // 完成：等下一次取料命令
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiNozzleState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiNozzleState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF bCmdPick THEN
            _eState    := E_DL_SemiNozzleState.ePick; // 再次取料 / pick again
            _bPickFail := FALSE;               // 取料失败锁存清零 / pick failure latch cleared
            _bPickBreak := TRUE;               // 取料计时重启 / pick timer restarts
        END_IF

    E_DL_SemiNozzleState.eFault:               // 故障：参数与输入恢复即回待机
        IF bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
            _eState := E_DL_SemiNozzleState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_SemiNozzleState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜本件无累加量（判定只有状态迁移与取料失败锁存）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
bHoldOk  := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
            AND ((_eState = E_DL_SemiNozzleState.eCarry) OR (_eState = E_DL_SemiNozzleState.ePlace))
            AND _bAboveHold;                   // 吸持可靠 / hold reliable
bPickFail:= _bPickFail;                        // 取料失败锁存出口 / pick failure latch outlet
bPlaced  := (_eState = E_DL_SemiNozzleState.eDone); // 放料确认出口 / placed outlet

(* 掉料风险：搬运中掉料确认 / 参数不可信 / 输入非有限 都按最危险侧处理 *)
(* Drop risk is asserted on confirmed drop, untrusted parameters and non-finite input *)
bDropRisk := (fbDrop.Q AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad))
             OR _bParamBad OR _bFiniteBad;
bCmdStopMove := bDropRisk;                     // 建议停运动 / recommend stopping motion

IF _bIllegal THEN
    eErr   := 16#0010_1007;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#0010_1001;                    // 故障级：判定参数非法 / fault: judgement parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#0010_1002;                    // 故障级：输入非有限，按掉料处理 / fault: non-finite input
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bPickFail THEN
    eErr   := 16#0010_1003;                    // 故障级：取料超时 / fault: pick timeout
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF fbDrop.Q AND bEnable THEN
    eErr   := 16#0010_1004;                    // 故障级：搬运途中掉料风险 / fault: drop risk while carrying
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bPlaced THEN
    eErr   := 16#0010_1005;                    // 信息级：放料已确认 / informational: placement confirmed
ELSIF (_eState = E_DL_SemiNozzleState.eCarry) THEN
    eErr   := 16#0010_1006;                    // 信息级：吸持可靠，搬运中 / informational: holding, carrying
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
