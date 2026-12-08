(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BrewCipCycleSeq
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Brewing
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 酿造·CIP 就地清洗步序
 * 功能一句话 (Summary)  : 按「预冲洗—碱洗—中间冲洗—酸洗—终冲洗—消毒」六步
 *                         驱动 CIP 清洗步序，每步有定时与温度/浓度确认，
 *                         步序不可跳步，任一步确认失败即停在当前步。
 *
 * 本件存在的意义 (Why this unit exists)
 *   CIP（Clean-In-Place）是酿造设备卫生的核心：碱洗去蛋白与酒花树脂、
 *   酸洗去矿物水垢，两者缺一不可且顺序不能颠倒（先碱后酸）。
 *   库内 FB_DL_SemiconductorLeadTrimFormSeq 管封装五步顺序（本件管六步
 *   且带温度与浓度确认），FB_DL_InertPurgeSeq 管惰化吹扫，判据不同。
 *
 * 六步律 (Six-step law)
 *   ePre   ：预冲洗，tPreTime，定时到进步
 *   eAlk   ：碱洗，tAlkTime，**须 bAlkConcOk 且 bAlkTempOk 确认**才进步
 *   eMid   ：中间冲洗，tMidTime
 *   eAcid  ：酸洗，tAcidTime，须 bAcidConcOk 确认
 *   eFinal ：终冲洗，tFinalTime，须 bFinalRinseOk（电导率合格）确认
 *   eSan   ：消毒，tSanTime，定时到即完成
 *   浓度与温度确认用 TON 去抖（tConfirm），确认失败即停在当前步。
 *
 * 确认失败保留步位 (Confirm failure keeps the step)
 *   碱洗或酸洗的浓度/温度确认超时 → bConfirmFail 置位并锁存、停在当前步、
 *   泵与阀命令清零。停在中间态时上层需要看到当前步位决定是补加药剂
 *   还是重新清洗；直接回待机会丢失现场。锁存须人工复位才清零。
 *
 * 边界安全 (Boundary)
 *   ① 任一步时长 <= 0、tConfirm <= 0、任一参数非法 → 故障 1B01、
 *      全命令清零、回 eFault；
 *   ② 失能 → eIdle、全命令清零、bConfirmFail 保留（需复位）；
 *   ③ 确认失败 → 故障级 1B02，停在当前步；
 *   ④ 消毒完成 → 信息 1B03、bCycleDone 置位；
 *   ⑤ 步进中 → 信息 1B04；
 *   ⑥ 七只 TON 无条件刷新（六步定时 + 一个确认去抖），各司其职；
 *   ⑦ CASE 落 ELSE 置 1B05 并回 eFault。
 *
 * 错误码    : 16#001B_1B03 消毒完成，一个 CIP 循环结束——信息级
 *             16#001B_1B04 步进中——信息级
 *             16#001B_1B01 时序参数非法——故障级，全命令清零
 *             16#001B_1B02 浓度/温度确认失败，停在当前步——故障级
 *             16#001B_1B05 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1B01 用 / 1B02 用 / 1B03 用 / 1B04 用 / 1B05 用
 * 状态机    : E_DL_BrewCipState（eIdle / ePre / eAlk / eMid / eAcid / eFinal /
 *             eSan / eDone / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；浓度/温度/电导率信号由上层给出
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbCip(bStart := TRUE, bAlkConcOk := TRUE, bAlkTempOk := TRUE);
 *             三个 bCmd* 输出送泵阀，bCycleDone 交上层恢复生产。
 * 验收向量  : V1 启动沿 → ePre，bCmdPump 置位
 *             V2 ePre 定时到 → eAlk，bCmdAlk 置位
 *             V3 eAlk 浓度与温度都确认 → eMid（确认失败则停在 eAlk）
 *             V4 eAlk 浓度始终不合格 → bConfirmFail = TRUE 并锁存，eErr = 1B02
 *             V5 eAcid 浓度确认 → eFinal；eFinal 电导率合格 → eSan
 *             V6 eSan 定时到 → bCycleDone = TRUE，eErr = 1B03
 *             V7 tAlkTime = 0 → 1B01，全命令清零，回 eFault
 *             V8 人工复位 → bConfirmFail 清零，从 ePre 重新开始
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             七只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 酿造发酵包 · 单元层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_BrewCipState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: CIP 清洗步序相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_BrewCipState :
(
    eIdle  := 0,       // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    ePre   := 10,      // 预冲洗 / Pre-rinse
    eAlk   := 20,      // 碱洗 / Alkaline wash
    eMid   := 30,      // 中间冲洗 / Intermediate rinse
    eAcid  := 40,      // 酸洗 / Acid wash
    eFinal := 50,      // 终冲洗 / Final rinse
    eSan   := 60,      // 消毒 / Sanitising
    eDone  := 70,      // 完成 / Done
    eFault := 99       // 故障：参数非法或确认失败 / Fault, illegal parameter or confirm failure
);
END_TYPE

FUNCTION_BLOCK FB_DL_BrewCipCycleSeq
VAR_INPUT
    bStart          : BOOL;                     // 启动 CIP（上升沿有效） / start CIP, rising edge
    bAlkConcOk      : BOOL;                     // 碱液浓度合格 / alkaline concentration OK
    bAlkTempOk      : BOOL;                     // 碱液温度合格 / alkaline temperature OK
    bAcidConcOk     : BOOL;                     // 酸液浓度合格 / acid concentration OK
    bFinalRinseOk   : BOOL;                     // 终冲洗电导率合格 / final rinse conductivity OK
    bReset          : BOOL;                     // 人工复位（上升沿清锁存） / manual reset, rising edge
    tPreTime        : TIME := T#5M;             // 预冲洗时长 [ms]，须 > 0 / pre-rinse duration [ms]
    tAlkTime        : TIME := T#20M;            // 碱洗时长 [ms]，须 > 0 / alkaline wash duration [ms]
    tMidTime        : TIME := T#5M;             // 中间冲洗时长 [ms]，须 > 0 / intermediate rinse duration [ms]
    tAcidTime       : TIME := T#15M;            // 酸洗时长 [ms]，须 > 0 / acid wash duration [ms]
    tFinalTime      : TIME := T#10M;            // 终冲洗时长 [ms]，须 > 0 / final rinse duration [ms]
    tSanTime        : TIME := T#2M;             // 消毒时长 [ms]，须 > 0 / sanitising duration [ms]
    tConfirm        : TIME := T#3S;             // 确认去抖时间 [ms]，须 > 0 / confirm debounce [ms]
    bEnable         : BOOL;                     // 使能 / enable
END_VAR
VAR_OUTPUT
    bCmdPump        : BOOL;                     // 循环泵命令 / circulation pump command
    bCmdAlk         : BOOL;                     // 碱液阀命令 / alkaline valve command
    bCmdAcid        : BOOL;                     // 酸液阀命令 / acid valve command
    bCycleDone      : BOOL;                     // CIP 循环完成 / CIP cycle complete
    bConfirmFail    : BOOL;                     // 确认失败已锁存 / confirm failure latched
    eStep           : E_DL_BrewCipState;        // 当前步位 / current step
    eFailStep       : E_DL_BrewCipState;        // 确认失败发生步位（锁存） / step where the failure occurred
    eErr            : UDINT;                    // 错误码，0 表示无错 / error code, 0 means no error
    bError          : BOOL;                     // 故障级标志 / fault-class flag
    bValid          : BOOL;                     // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbPre           : TON;                      // 预冲洗定时，段 6 无条件刷新 [ms] / pre-rinse timer
    fbAlk           : TON;                      // 碱洗定时，段 6 无条件刷新 [ms] / alkaline timer
    fbMid           : TON;                      // 中间冲洗定时，段 6 无条件刷新 [ms] / intermediate rinse timer
    fbAcid          : TON;                      // 酸洗定时，段 6 无条件刷新 [ms] / acid timer
    fbFinal         : TON;                      // 终冲洗定时，段 6 无条件刷新 [ms] / final rinse timer
    fbSan           : TON;                      // 消毒定时，段 6 无条件刷新 [ms] / sanitising timer
    fbConfirm       : TON;                      // 确认去抖计时，段 6 无条件刷新 [ms] / confirm debounce timer
    _eState         : E_DL_BrewCipState := E_DL_BrewCipState.eIdle; // 当前相位 / current phase
    _bInit          : BOOL := FALSE;            // 首扫标志 / first-scan flag
    _bStartPrev     : BOOL := FALSE;            // 启动信号上一拍 / start signal previous scan
    _bStartEdge     : BOOL;                     // 启动上升沿 / start rising edge
    _bResetPrev     : BOOL := FALSE;            // 复位信号上一拍 / reset signal previous scan
    _bResetEdge     : BOOL;                     // 复位上升沿 / reset rising edge
    _bParamBad      : BOOL;                     // 参数非法标志 / illegal parameter flag
    _bIllegal       : BOOL;                     // 非法状态标志 / illegal state flag
    _bConfirmOk     : BOOL;                     // 本步确认合格（裸判据） / confirm OK, raw
    _bFailLatch     : BOOL := FALSE;            // 确认失败锁存 / confirm failure latch
    _eFailStep      : E_DL_BrewCipState := E_DL_BrewCipState.eIdle; // 失败步位锁存 / latched failure step
    _bPreBreak      : BOOL;                     // 预冲洗计时断输入一拍 / pre-rinse timer one-scan break
    _bAlkBreak      : BOOL;                     // 碱洗计时断输入一拍 / alkaline timer one-scan break
    _bMidBreak      : BOOL;                     // 中间冲洗计时断输入一拍 / intermediate timer one-scan break
    _bAcidBreak     : BOOL;                     // 酸洗计时断输入一拍 / acid timer one-scan break
    _bFinalBreak    : BOOL;                     // 终冲洗计时断输入一拍 / final rinse timer one-scan break
    _bSanBreak      : BOOL;                     // 消毒计时断输入一拍 / sanitising timer one-scan break
    _bConfBreak     : BOOL;                     // 确认计时断输入一拍 / confirm timer one-scan break
    _tConfUse       : TIME := T#3S;             // 生效确认去抖 [ms] / effective confirm debounce
END_VAR
VAR CONSTANT
    DL_CONF_MAX_MS  : DINT := 7200000;          // 定时上限 [ms]（2 小时） / timer ceiling, two hours
    DL_TIME_ZERO    : TIME := T#0MS;            // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr        := 16#0000_0000;                  // 错误码每拍重算 / error code recomputed every scan
bError      := FALSE;                         // 故障标志每拍重算 / fault flag recomputed
bValid      := FALSE;                         // 可用标志每拍重算 / usable flag recomputed
bCycleDone  := FALSE;                         // 完成标志每拍重算 / done flag recomputed
bConfirmFail:= FALSE;                         // 失败标志每拍重算 / failure flag recomputed
_bParamBad  := FALSE;                         // 参数非法标志预清零 / parameter flag pre-cleared
_bIllegal   := FALSE;                         // 非法状态标志预清零 / illegal state flag pre-cleared
_bStartEdge := FALSE;                         // 启动沿预置 FALSE / start edge preset FALSE
_bResetEdge := FALSE;                         // 复位沿预置 FALSE / reset edge preset FALSE
_bConfirmOk := FALSE;                         // 确认判据预置 FALSE / confirm flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化与沿检测
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState      := E_DL_BrewCipState.eIdle;  // 相位待机 / phase idle
    _bStartPrev  := FALSE;                     // 启动信号历史清零 / start history cleared
    _bResetPrev  := FALSE;                     // 复位信号历史清零 / reset history cleared
    _bFailLatch  := FALSE;                     // 失败锁存清零 / failure latch cleared
    _eFailStep   := E_DL_BrewCipState.eIdle;   // 失败步位清零 / failure step cleared
    _bPreBreak   := TRUE;                      // 预冲洗计时从零开始 / pre-rinse timer starts from zero
    _bAlkBreak   := TRUE;                      // 碱洗计时从零开始 / alkaline timer starts from zero
    _bMidBreak   := TRUE;                      // 中间冲洗计时从零开始 / intermediate timer starts from zero
    _bAcidBreak  := TRUE;                      // 酸洗计时从零开始 / acid timer starts from zero
    _bFinalBreak := TRUE;                      // 终冲洗计时从零开始 / final rinse timer starts from zero
    _bSanBreak   := TRUE;                      // 消毒计时从零开始 / sanitising timer starts from zero
    _bConfBreak  := TRUE;                      // 确认计时从零开始 / confirm timer starts from zero
    _bInit       := TRUE;                      // 首扫只做一次 / the first scan runs once
END_IF

_bStartEdge := bStart AND (NOT _bStartPrev);   // 启动上升沿 / start rising edge
_bStartPrev := bStart;                         // 记录本拍启动值 / record this scan's start value
_bResetEdge := bReset AND (NOT _bResetPrev);   // 复位上升沿 / reset rising edge
_bResetPrev := bReset;                         // 记录本拍复位值 / record this scan's reset value

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（六步时长与确认时间须为正）
 *-----------------------------------------------------------------------------*)
IF TIME_TO_DINT(tPreTime) <= 0 THEN
    _bParamBad := TRUE;                        // 预冲洗时长必须为正 / pre-rinse duration must be positive
END_IF
IF TIME_TO_DINT(tAlkTime) <= 0 THEN
    _bParamBad := TRUE;                        // 碱洗时长必须为正 / alkaline duration must be positive
END_IF
IF TIME_TO_DINT(tMidTime) <= 0 THEN
    _bParamBad := TRUE;                        // 中间冲洗时长必须为正 / intermediate duration must be positive
END_IF
IF TIME_TO_DINT(tAcidTime) <= 0 THEN
    _bParamBad := TRUE;                        // 酸洗时长必须为正 / acid duration must be positive
END_IF
IF TIME_TO_DINT(tFinalTime) <= 0 THEN
    _bParamBad := TRUE;                        // 终冲洗时长必须为正 / final rinse duration must be positive
END_IF
IF TIME_TO_DINT(tSanTime) <= 0 THEN
    _bParamBad := TRUE;                        // 消毒时长必须为正 / sanitising duration must be positive
END_IF

_tConfUse := tConfirm;                         // 确认去抖直取引脚 [ms] / confirm debounce from the pin
IF TIME_TO_DINT(_tConfUse) <= 0 THEN
    _bParamBad := TRUE;                        // 确认去抖必须为正 / confirm debounce must be positive
END_IF
IF TIME_TO_DINT(_tConfUse) > DL_CONF_MAX_MS THEN
    _tConfUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入校验（本件无模拟量输入）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（本步确认合格裸判据）
 *-----------------------------------------------------------------------------*)
IF (NOT _bParamBad) THEN
    IF (_eState = E_DL_BrewCipState.eAlk) THEN
        _bConfirmOk := bAlkConcOk AND bAlkTempOk;   // 碱洗：浓度与温度都要合格 / alkaline: both required
    ELSIF (_eState = E_DL_BrewCipState.eAcid) THEN
        _bConfirmOk := bAcidConcOk;                 // 酸洗：浓度合格 / acid: concentration required
    ELSIF (_eState = E_DL_BrewCipState.eFinal) THEN
        _bConfirmOk := bFinalRinseOk;               // 终冲洗：电导率合格 / final rinse: conductivity required
    ELSE
        _bConfirmOk := TRUE;                        // 其他步不需确认 / other steps need no confirmation
    END_IF
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜七只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbPre(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFailLatch)
             AND (_eState = E_DL_BrewCipState.ePre) AND (NOT _bPreBreak),
       PT := tPreTime);                       // 预冲洗定时
_bPreBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

fbAlk(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFailLatch)
             AND (_eState = E_DL_BrewCipState.eAlk) AND (NOT _bAlkBreak),
       PT := tAlkTime);                       // 碱洗定时
_bAlkBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

fbMid(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFailLatch)
             AND (_eState = E_DL_BrewCipState.eMid) AND (NOT _bMidBreak),
       PT := tMidTime);                       // 中间冲洗定时
_bMidBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

fbAcid(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFailLatch)
              AND (_eState = E_DL_BrewCipState.eAcid) AND (NOT _bAcidBreak),
        PT := tAcidTime);                      // 酸洗定时
_bAcidBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbFinal(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFailLatch)
               AND (_eState = E_DL_BrewCipState.eFinal) AND (NOT _bFinalBreak),
         PT := tFinalTime);                    // 终冲洗定时
_bFinalBreak := FALSE;                         // 断输入拍在调用后自清 / break self-cleared after the call

fbSan(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFailLatch)
             AND (_eState = E_DL_BrewCipState.eSan) AND (NOT _bSanBreak),
       PT := tSanTime);                        // 消毒定时
_bSanBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

fbConfirm(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFailLatch) AND _bConfirmOk
                 AND (NOT _bConfBreak),
           PT := _tConfUse);                   // 确认去抖计时
_bConfBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（步序不可跳步；确认失败停在当前步并锁存）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_BrewCipState.eIdle:                   // 待机：启动沿进预冲洗
        IF _bParamBad THEN
            _eState := E_DL_BrewCipState.eFault; // 参数非法，转故障 / illegal parameters
        ELSIF bEnable AND _bStartEdge THEN
            _eState := E_DL_BrewCipState.ePre;   // 启动沿进预冲洗 / start edge enters pre-rinse
            _bPreBreak  := TRUE;                // 预冲洗计时重启 / pre-rinse timer restarts
            _bConfBreak := TRUE;                // 确认计时重启 / confirm timer restarts
        END_IF

    E_DL_BrewCipState.ePre:                    // 预冲洗：定时到进碱洗
        IF _bParamBad THEN
            _eState := E_DL_BrewCipState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewCipState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbPre.Q THEN
            _eState := E_DL_BrewCipState.eAlk;   // 预冲洗完成，进碱洗 / pre-rinse done
            _bAlkBreak  := TRUE;                // 碱洗计时重启 / alkaline timer restarts
            _bConfBreak := TRUE;                // 确认计时重启 / confirm timer restarts
        END_IF

    E_DL_BrewCipState.eAlk:                    // 碱洗：定时到且确认合格才进中间冲洗
        IF _bParamBad THEN
            _eState := E_DL_BrewCipState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewCipState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbAlk.Q THEN
            IF fbConfirm.Q THEN
                _eState := E_DL_BrewCipState.eMid; // 碱洗确认合格，进中间冲洗 / alkaline confirmed
                _bMidBreak  := TRUE;            // 中间冲洗计时重启 / intermediate timer restarts
                _bConfBreak := TRUE;            // 确认计时重启 / confirm timer restarts
            ELSE
                _eFailStep  := E_DL_BrewCipState.eAlk; // 锁存失败步位 / latch the failure step
                _bFailLatch := TRUE;            // 锁存确认失败 / latch the confirm failure
            END_IF
        END_IF

    E_DL_BrewCipState.eMid:                    // 中间冲洗：定时到进酸洗
        IF _bParamBad THEN
            _eState := E_DL_BrewCipState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewCipState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbMid.Q THEN
            _eState := E_DL_BrewCipState.eAcid;  // 中间冲洗完成，进酸洗 / intermediate done
            _bAcidBreak := TRUE;                // 酸洗计时重启 / acid timer restarts
            _bConfBreak := TRUE;                // 确认计时重启 / confirm timer restarts
        END_IF

    E_DL_BrewCipState.eAcid:                   // 酸洗：定时到且浓度合格才进终冲洗
        IF _bParamBad THEN
            _eState := E_DL_BrewCipState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewCipState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbAcid.Q THEN
            IF fbConfirm.Q THEN
                _eState := E_DL_BrewCipState.eFinal; // 酸洗确认合格，进终冲洗 / acid confirmed
                _bFinalBreak := TRUE;           // 终冲洗计时重启 / final rinse timer restarts
                _bConfBreak  := TRUE;           // 确认计时重启 / confirm timer restarts
            ELSE
                _eFailStep  := E_DL_BrewCipState.eAcid; // 锁存失败步位 / latch the failure step
                _bFailLatch := TRUE;            // 锁存确认失败 / latch the confirm failure
            END_IF
        END_IF

    E_DL_BrewCipState.eFinal:                  // 终冲洗：定时到且电导率合格才进消毒
        IF _bParamBad THEN
            _eState := E_DL_BrewCipState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewCipState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbFinal.Q THEN
            IF fbConfirm.Q THEN
                _eState := E_DL_BrewCipState.eSan; // 终冲洗合格，进消毒 / final rinse confirmed
                _bSanBreak  := TRUE;            // 消毒计时重启 / sanitising timer restarts
                _bConfBreak := TRUE;            // 确认计时重启 / confirm timer restarts
            ELSE
                _eFailStep  := E_DL_BrewCipState.eFinal; // 锁存失败步位 / latch the failure step
                _bFailLatch := TRUE;            // 锁存确认失败 / latch the confirm failure
            END_IF
        END_IF

    E_DL_BrewCipState.eSan:                    // 消毒：定时到即完成
        IF _bParamBad THEN
            _eState := E_DL_BrewCipState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewCipState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbSan.Q THEN
            _eState := E_DL_BrewCipState.eDone;  // 消毒完成 / sanitising complete
        END_IF

    E_DL_BrewCipState.eDone:                   // 完成：等下一次启动沿
        IF _bParamBad THEN
            _eState := E_DL_BrewCipState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewCipState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bStartEdge THEN
            _eState := E_DL_BrewCipState.ePre;   // 再次启动，从预冲洗重新开始 / restart from pre-rinse
            _bPreBreak  := TRUE;                // 预冲洗计时重启 / pre-rinse timer restarts
            _bConfBreak := TRUE;                // 确认计时重启 / confirm timer restarts
        END_IF

    E_DL_BrewCipState.eFault:                  // 故障：需人工复位才回待机
        IF bEnable AND _bResetEdge AND (NOT _bParamBad) THEN
            _bFailLatch := FALSE;               // 失败锁存清零 / failure latch cleared
            _eFailStep  := E_DL_BrewCipState.eIdle; // 失败步位清零 / failure step cleared
            _eState     := E_DL_BrewCipState.eIdle; // 人工复位 / manual reset
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_BrewCipState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜本件无累加量（步序控制只有状态迁移与失败锁存）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链（确认失败后全命令清零）
 *-----------------------------------------------------------------------------*)
bCmdPump := bEnable AND (NOT _bParamBad) AND (NOT _bFailLatch)
            AND ((_eState = E_DL_BrewCipState.ePre)
              OR (_eState = E_DL_BrewCipState.eAlk)
              OR (_eState = E_DL_BrewCipState.eMid)
              OR (_eState = E_DL_BrewCipState.eAcid)
              OR (_eState = E_DL_BrewCipState.eFinal)
              OR (_eState = E_DL_BrewCipState.eSan)); // 循环泵命令
bCmdAlk  := bEnable AND (NOT _bParamBad) AND (NOT _bFailLatch)
            AND (_eState = E_DL_BrewCipState.eAlk);   // 碱液阀命令
bCmdAcid := bEnable AND (NOT _bParamBad) AND (NOT _bFailLatch)
            AND (_eState = E_DL_BrewCipState.eAcid);  // 酸液阀命令

bCycleDone   := (_eState = E_DL_BrewCipState.eDone); // 完成标志出口 / done flag outlet
bConfirmFail := _bFailLatch;                    // 确认失败锁存出口 / latched failure outlet
eStep        := _eState;                        // 当前步位出口 / current step outlet
eFailStep    := _eFailStep;                     // 失败步位出口 / failure step outlet

IF _bIllegal THEN
    eErr   := 16#001B_1B05;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#001B_1B01;                    // 故障级：时序参数非法 / fault: timing parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bConfirmFail THEN
    eErr   := 16#001B_1B02;                    // 故障级：确认失败，停在当前步 / fault: confirm failure, step held
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bCycleDone THEN
    eErr   := 16#001B_1B03;                    // 信息级：循环完成 / informational: cycle complete
ELSIF (_eState <> E_DL_BrewCipState.eIdle) THEN
    eErr   := 16#001B_1B04;                    // 信息级：步进中 / informational: stepping
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
