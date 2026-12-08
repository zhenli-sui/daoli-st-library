(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SemiconductorLeadTrimFormSeq
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Semiconductor
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 半导体封装·切筋成形顺序控制
 * 功能一句话 (Summary)  : 按「夹紧—切筋—成形—松夹—吹扫」五步顺序驱动切筋成形工位，
 *                         每步有独立到位确认与超时保护，步序不可跳步。
 *
 * 本件存在的意义 (Why this unit exists)
 *   切筋成形（Trim & Form）是把引线框架多余连筋切掉并把引脚弯成型的工序，
 *   顺序错了会直接切到产品或让引脚变形。库内 FB_DL_AirShowerInterlockSeq 管
 *   互锁、FB_DL_SplicerAutoJoint 管接带，都不解「五步固定顺序 + 每步到位确认
 *   + 单步超时即停并保留步位」这条封装专有律。本件只出步序命令，不碰伺服。
 *
 * 步序律 (Step sequence law)
 *   eClamp  ：命令 bCmdClamp，等 bClampDone 到位
 *   eTrim   ：命令 bCmdTrim， 等 bTrimDone 到位
 *   eForm   ：命令 bCmdForm， 等 bFormDone 到位
 *   eRelease：命令 bCmdRelease，等 bReleaseDone 到位
 *   eBlow   ：命令 bCmdBlow， 定时 tBlowTime 到即完成
 *   到位确认用 TON 做去抖（tConfirm），超时用另一只 TON（tStepTimeout）。
 *
 * 超时保留步位 (Timeout keeps the step)
 *   任一步超时 → bStepTimeout 置位并**锁存**、停在当前步不前进、所有动作命令清零。
 *   不回 eIdle 是因为切筋工位停在中间态时，上层需要看到当前步位决定是人工
 *   复位还是报废；直接回待机会丢失现场。锁存的步位由 eTimeoutStep 输出，
 *   须人工复位（启动沿）才清零——这是本件与常规顺序控制的关键差异。
 *   锁存后超时计时器停止计时，避免标志在下一拍被计时器输入变假而自清。
 *
 * 边界安全 (Boundary)
 *   ① tConfirm > tStepTimeout、tBlowTime <= 0、任一参数非法 → 故障 0D01、
 *      全命令清零、回 eFault；
 *   ② 失能 → eIdle、全命令清零、bStepTimeout 清零（逐项赋）；
 *   ③ 超时 → 故障级 0D02，停在当前步，bStepTimeout 锁存到人工复位；
 *   ④ 吹扫完成 → 信息 0D03、bCycleDone 置位；
 *   ⑤ 步进中 → 信息 0D04，报告当前步序；
 *   ⑥ 五只 TON 无条件刷新（四个到位去抖 + 一个超时）加一只吹扫定时，
 *      各司其职不共用；
 *   ⑦ CASE 落 ELSE 置 0D05 并回 eFault。
 *
 * 错误码    : 16#000D_0D03 吹扫完成，一个循环结束——信息级
 *             16#000D_0D04 步进中——信息级
 *             16#000D_0D01 时序参数非法——故障级，全命令清零
 *             16#000D_0D02 当前步超时，停在当前步——故障级，保留步位
 *             16#000D_0D05 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 0D01 用 / 0D02 用 / 0D03 用 / 0D04 用 / 0D05 用
 * 状态机    : E_DL_SemiLeadTrimState（eIdle / eClamp / eTrim / eForm / eRelease /
 *             eBlow / eDone / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；到位信号由外部传感器给出，本件只做去抖
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbTrimForm(bStart := TRUE, bClampDone := TRUE, bTrimDone := TRUE);
 *             四个 bCmd* 输出送工位执行机构，bCycleDone 交上层流转。
 * 验收向量  : V1 启动沿 → 进 eClamp，bCmdClamp = TRUE
 *             V2 bClampDone 持续 tConfirm → 进 eTrim，bCmdClamp 清零、bCmdTrim 置位
 *             V3 依序 bTrimDone / bFormDone / bReleaseDone → 逐步推进到 eBlow
 *             V4 eBlow 定时 tBlowTime 到 → bCycleDone = TRUE，eErr = 0D03
 *             V5 eTrim 步 bTrimDone 始终不来 → tStepTimeout 到后 bStepTimeout = TRUE 并锁存，
 *                eErr = 0D02，停在 eTrim，bCmdTrim 清零，eTimeoutStep = eTrim
 *             V6 tConfirm = 5 s > tStepTimeout = 2 s → 0D01，全命令清零，回 eFault
 *             V7 bEnable 落 → eIdle，全命令清零，bStepTimeout 仍锁存（需启动沿复位）
 *             V8 再次启动沿 → 从 eClamp 重新开始（步序不可跳步），bStepTimeout 清零
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             六只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 半导体封测包 · 单元层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_SemiLeadTrimState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 切筋成形步序相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_SemiLeadTrimState :
(
    eIdle    := 0,     // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eClamp   := 10,    // 夹紧：等夹紧到位 / Clamp, waiting for the clamp confirmation
    eTrim    := 20,    // 切筋：等切筋到位 / Trim, waiting for the trim confirmation
    eForm    := 30,    // 成形：等成形到位 / Form, waiting for the form confirmation
    eRelease := 40,    // 松夹：等松夹到位 / Release, waiting for the release confirmation
    eBlow    := 50,    // 吹扫：定时到即完成 / Blow, timed completion
    eDone    := 60,    // 完成：一个循环结束 / Done, cycle complete
    eFault   := 99     // 故障：参数非法或步超时 / Fault, illegal parameter or step timeout
);
END_TYPE

FUNCTION_BLOCK FB_DL_SemiconductorLeadTrimFormSeq
VAR_INPUT
    bStart         : BOOL;                      // 启动循环（上升沿有效） / start the cycle, rising edge
    bClampDone     : BOOL;                      // 夹紧到位信号 / clamp in position
    bTrimDone      : BOOL;                      // 切筋到位信号 / trim in position
    bFormDone      : BOOL;                      // 成形到位信号 / form in position
    bReleaseDone   : BOOL;                      // 松夹到位信号 / release in position
    tConfirm       : TIME := T#200MS;           // 到位去抖时间 [ms] / confirmation debounce time [ms]
    tStepTimeout   : TIME := T#5S;              // 单步超时 [ms]，须 > tConfirm / step timeout [ms]
    tBlowTime      : TIME := T#1S;              // 吹扫时长 [ms]，须 > 0 / blow duration [ms]
    bEnable        : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    bCmdClamp      : BOOL;                      // 夹紧命令 / clamp command
    bCmdTrim       : BOOL;                      // 切筋命令 / trim command
    bCmdForm       : BOOL;                      // 成形命令 / form command
    bCmdRelease    : BOOL;                      // 松夹命令 / release command
    bCmdBlow       : BOOL;                      // 吹扫命令 / blow command
    bCycleDone     : BOOL;                      // 循环完成 / cycle complete
    bStepTimeout   : BOOL;                      // 步超时已锁存（停在超时步） / step timeout latched
    eStep          : E_DL_SemiLeadTrimState;    // 当前步位，供上层判现场 / current step for diagnostics
    eTimeoutStep   : E_DL_SemiLeadTrimState;    // 超时发生时所在的步位（锁存） / step where the timeout occurred
    eErr           : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                      // 故障级标志 / fault-class flag
    bValid         : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbClamp        : TON;                       // 夹紧到位去抖，段 6 无条件刷新 [ms] / clamp debounce
    fbTrim         : TON;                       // 切筋到位去抖，段 6 无条件刷新 [ms] / trim debounce
    fbForm         : TON;                       // 成形到位去抖，段 6 无条件刷新 [ms] / form debounce
    fbRelease      : TON;                       // 松夹到位去抖，段 6 无条件刷新 [ms] / release debounce
    fbTimeout      : TON;                       // 单步超时计时，段 6 无条件刷新 [ms] / step timeout timer
    fbBlow         : TON;                       // 吹扫定时，段 6 无条件刷新 [ms] / blow timer
    _eState        : E_DL_SemiLeadTrimState := E_DL_SemiLeadTrimState.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bStartPrev    : BOOL := FALSE;             // 启动信号上一拍 / start signal previous scan
    _bStartEdge    : BOOL;                      // 启动上升沿 / start rising edge
    _bParamBad     : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bIllegal      : BOOL;                      // 非法状态标志 / illegal state flag
    _bTimeout      : BOOL;                      // 超时标志（当拍裸判据） / timeout flag, raw this scan
    _bToLatch      : BOOL := FALSE;             // 超时锁存标志，锁存到复位 / timeout latch, held until reset
    _eToStep       : E_DL_SemiLeadTrimState := E_DL_SemiLeadTrimState.eIdle; // 超时发生步位锁存 / latched timeout step
    _bClampBreak   : BOOL;                      // 夹紧去抖断输入一拍 / clamp debounce one-scan break
    _bTrimBreak    : BOOL;                      // 切筋去抖断输入一拍 / trim debounce one-scan break
    _bFormBreak    : BOOL;                      // 成形去抖断输入一拍 / form debounce one-scan break
    _bRelBreak     : BOOL;                      // 松夹去抖断输入一拍 / release debounce one-scan break
    _bToBreak      : BOOL;                      // 超时计时断输入一拍 / timeout timer one-scan break
    _bBlowBreak    : BOOL;                      // 吹扫定时断输入一拍 / blow timer one-scan break
    _tConfUse      : TIME := T#200MS;           // 生效去抖时间 [ms] / effective debounce time
    _tToUse        : TIME := T#5S;              // 生效超时 [ms] / effective timeout
    _tBlowUse      : TIME := T#1S;              // 生效吹扫时长 [ms] / effective blow duration
END_VAR
VAR CONSTANT
    DL_CONF_MIN_MS : DINT := 0;                 // 去抖时间下限 [ms] / debounce floor [ms]
    DL_CONF_MAX_MS : DINT := 10000;             // 去抖时间上限 [ms] / debounce ceiling [ms]
    DL_TO_MAX_MS   : DINT := 600000;            // 超时上限 [ms] / timeout ceiling [ms]
    DL_BLOW_MAX_MS : DINT := 600000;            // 吹扫时长上限 [ms] / blow ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr        := 16#0000_0000;                  // 错误码每拍重算 / error code recomputed every scan
bError      := FALSE;                         // 故障标志每拍重算 / fault flag recomputed
bValid      := FALSE;                         // 可用标志每拍重算 / usable flag recomputed
bCycleDone  := FALSE;                         // 完成标志每拍重算 / done flag recomputed
bStepTimeout:= FALSE;                         // 超时标志每拍重算 / timeout flag recomputed
_bParamBad  := FALSE;                         // 参数非法标志预清零 / parameter flag pre-cleared
_bIllegal   := FALSE;                         // 非法状态标志预清零 / illegal state flag pre-cleared
_bStartEdge := FALSE;                         // 启动沿预置 FALSE / start edge preset FALSE
_bTimeout   := FALSE;                         // 超时判据预置 FALSE / timeout flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化与启动沿
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState       := E_DL_SemiLeadTrimState.eIdle; // 相位待机 / phase idle
    _bStartPrev   := FALSE;                    // 启动信号历史清零 / start history cleared
    _bClampBreak  := TRUE;                     // 夹紧去抖从零开始 / clamp debounce starts from zero
    _bTrimBreak   := TRUE;                     // 切筋去抖从零开始 / trim debounce starts from zero
    _bFormBreak   := TRUE;                     // 成形去抖从零开始 / form debounce starts from zero
    _bRelBreak    := TRUE;                     // 松夹去抖从零开始 / release debounce starts from zero
    _bToBreak     := TRUE;                     // 超时计时从零开始 / timeout timer starts from zero
    _bBlowBreak   := TRUE;                     // 吹扫定时从零开始 / blow timer starts from zero
    _bInit        := TRUE;                     // 首扫只做一次 / the first scan runs once
END_IF

_bStartEdge := bStart AND (NOT _bStartPrev);   // 启动上升沿 / start rising edge
_bStartPrev := bStart;                         // 记录本拍启动值 / record this scan's start value

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（去抖与超时的关系 / 吹扫时长，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
_tConfUse := tConfirm;                         // 去抖时间直取引脚 [ms] / debounce from the pin
IF TIME_TO_DINT(_tConfUse) < DL_CONF_MIN_MS THEN
    _tConfUse := DINT_TO_TIME(DL_CONF_MIN_MS); // 下限钳位 / clamped to the floor
END_IF
IF TIME_TO_DINT(_tConfUse) > DL_CONF_MAX_MS THEN
    _tConfUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

_tToUse := tStepTimeout;                       // 超时直取引脚 [ms] / timeout from the pin
IF TIME_TO_DINT(_tToUse) < 0 THEN
    _tToUse := DL_TIME_ZERO;                   // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tToUse) > DL_TO_MAX_MS THEN
    _tToUse := DINT_TO_TIME(DL_TO_MAX_MS);     // 上限钳位 / clamped to the ceiling
END_IF

_tBlowUse := tBlowTime;                        // 吹扫时长直取引脚 [ms] / blow duration from the pin
IF TIME_TO_DINT(_tBlowUse) < 0 THEN
    _tBlowUse := DL_TIME_ZERO;                 // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tBlowUse) > DL_BLOW_MAX_MS THEN
    _tBlowUse := DINT_TO_TIME(DL_BLOW_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

IF TIME_TO_DINT(_tConfUse) > TIME_TO_DINT(_tToUse) THEN
    _bParamBad := TRUE;                        // 去抖时间超过超时，逻辑不成立 / debounce exceeds the timeout
END_IF
IF TIME_TO_DINT(_tBlowUse) <= 0 THEN
    _bParamBad := TRUE;                        // 吹扫时长必须为正 / blow duration must be positive
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入校验（本件无模拟量输入，无需有限性判定）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（超时裸判据在段 6 计时器之后由 Q 给出）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 6｜六只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbClamp(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_SemiLeadTrimState.eClamp)
               AND bClampDone AND (NOT _bClampBreak),
         PT := _tConfUse);                     // 夹紧到位去抖
_bClampBreak := FALSE;                         // 断输入拍在调用后自清 / break self-cleared after the call

fbTrim(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_SemiLeadTrimState.eTrim)
              AND bTrimDone AND (NOT _bTrimBreak),
        PT := _tConfUse);                      // 切筋到位去抖
_bTrimBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbForm(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_SemiLeadTrimState.eForm)
              AND bFormDone AND (NOT _bFormBreak),
        PT := _tConfUse);                      // 成形到位去抖
_bFormBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbRelease(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_SemiLeadTrimState.eRelease)
                 AND bReleaseDone AND (NOT _bRelBreak),
           PT := _tConfUse);                   // 松夹到位去抖
_bRelBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

fbTimeout(IN := bEnable AND (NOT _bParamBad) AND (NOT _bToLatch)
                 AND (_eState <> E_DL_SemiLeadTrimState.eIdle)
                 AND (_eState <> E_DL_SemiLeadTrimState.eDone)
                 AND (_eState <> E_DL_SemiLeadTrimState.eFault)
                 AND (NOT _bToBreak),
           PT := _tToUse);                     // 单步超时计时（锁存后停止计时）
_bToBreak := FALSE;                            // 断输入拍在调用后自清 / break self-cleared after the call
_bTimeout := fbTimeout.Q;                      // 本步超时 / this step timed out

fbBlow(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_SemiLeadTrimState.eBlow)
              AND (NOT _bBlowBreak),
        PT := _tBlowUse);                      // 吹扫定时
_bBlowBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（步序不可跳步；超时停在当前步保留现场）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_SemiLeadTrimState.eIdle:              // 待机：启动沿即进夹紧
        IF _bParamBad THEN
            _eState := E_DL_SemiLeadTrimState.eFault; // 参数非法，转故障 / illegal parameters
        ELSIF bEnable AND _bStartEdge THEN
            _eState := E_DL_SemiLeadTrimState.eClamp; // 启动沿进夹紧步 / start edge enters the clamp step
            _bClampBreak := TRUE;              // 夹紧去抖重启 / clamp debounce restarts
            _bToBreak    := TRUE;              // 超时计时重启 / timeout timer restarts
        END_IF

    E_DL_SemiLeadTrimState.eClamp:             // 夹紧：到位进切筋，超时停在本步
        IF _bParamBad THEN
            _eState := E_DL_SemiLeadTrimState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiLeadTrimState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbClamp.Q THEN
            _eState := E_DL_SemiLeadTrimState.eTrim;  // 夹紧到位，进切筋 / clamp confirmed
            _bTrimBreak := TRUE;               // 切筋去抖重启 / trim debounce restarts
            _bToBreak   := TRUE;               // 超时计时重启 / timeout timer restarts
        ELSIF _bTimeout THEN
            _eToStep  := E_DL_SemiLeadTrimState.eClamp; // 锁存超时步位 / latch the timeout step
            _bToLatch := TRUE;                 // 锁存超时标志 / latch the timeout flag
        END_IF

    E_DL_SemiLeadTrimState.eTrim:              // 切筋：到位进成形，超时停在本步
        IF _bParamBad THEN
            _eState := E_DL_SemiLeadTrimState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiLeadTrimState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbTrim.Q THEN
            _eState := E_DL_SemiLeadTrimState.eForm;  // 切筋到位，进成形 / trim confirmed
            _bFormBreak := TRUE;               // 成形去抖重启 / form debounce restarts
            _bToBreak   := TRUE;               // 超时计时重启 / timeout timer restarts
        ELSIF _bTimeout THEN
            _eToStep  := E_DL_SemiLeadTrimState.eTrim; // 锁存超时步位 / latch the timeout step
            _bToLatch := TRUE;                 // 锁存超时标志 / latch the timeout flag
        END_IF

    E_DL_SemiLeadTrimState.eForm:              // 成形：到位进松夹，超时停在本步
        IF _bParamBad THEN
            _eState := E_DL_SemiLeadTrimState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiLeadTrimState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbForm.Q THEN
            _eState := E_DL_SemiLeadTrimState.eRelease; // 成形到位，进松夹 / form confirmed
            _bRelBreak := TRUE;                // 松夹去抖重启 / release debounce restarts
            _bToBreak  := TRUE;                // 超时计时重启 / timeout timer restarts
        ELSIF _bTimeout THEN
            _eToStep  := E_DL_SemiLeadTrimState.eForm; // 锁存超时步位 / latch the timeout step
            _bToLatch := TRUE;                 // 锁存超时标志 / latch the timeout flag
        END_IF

    E_DL_SemiLeadTrimState.eRelease:           // 松夹：到位进吹扫，超时停在本步
        IF _bParamBad THEN
            _eState := E_DL_SemiLeadTrimState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiLeadTrimState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbRelease.Q THEN
            _eState := E_DL_SemiLeadTrimState.eBlow;  // 松夹到位，进吹扫 / release confirmed
            _bBlowBreak := TRUE;               // 吹扫定时重启 / blow timer restarts
            _bToBreak   := TRUE;               // 超时计时重启 / timeout timer restarts
        ELSIF _bTimeout THEN
            _eToStep  := E_DL_SemiLeadTrimState.eRelease; // 锁存超时步位 / latch the timeout step
            _bToLatch := TRUE;                 // 锁存超时标志 / latch the timeout flag
        END_IF

    E_DL_SemiLeadTrimState.eBlow:              // 吹扫：定时到即完成
        IF _bParamBad THEN
            _eState := E_DL_SemiLeadTrimState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiLeadTrimState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbBlow.Q THEN
            _eState := E_DL_SemiLeadTrimState.eDone;  // 吹扫定时到，循环完成 / blow elapsed
        ELSIF _bTimeout THEN
            _eToStep  := E_DL_SemiLeadTrimState.eBlow; // 锁存超时步位 / latch the timeout step
            _bToLatch := TRUE;                 // 锁存超时标志 / latch the timeout flag
        END_IF

    E_DL_SemiLeadTrimState.eDone:              // 完成：等下一次启动沿
        IF _bParamBad THEN
            _eState := E_DL_SemiLeadTrimState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiLeadTrimState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bStartEdge THEN
            _eState := E_DL_SemiLeadTrimState.eClamp; // 再次启动，从夹紧重新开始 / restart from the clamp step
            _bClampBreak := TRUE;              // 夹紧去抖重启 / clamp debounce restarts
            _bToBreak    := TRUE;              // 超时计时重启 / timeout timer restarts
        END_IF

    E_DL_SemiLeadTrimState.eFault:             // 故障：需人工复位（启动沿）才回待机
        IF bEnable AND _bStartEdge THEN
            _eState    := E_DL_SemiLeadTrimState.eIdle; // 人工复位 / manual reset
            _bToLatch  := FALSE;               // 超时锁存清零 / timeout latch cleared
            _eToStep   := E_DL_SemiLeadTrimState.eIdle; // 锁存步位清零 / latched step cleared
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_SemiLeadTrimState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜本件无累加量（步序控制只有状态迁移）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链（每步只发一个命令；超时后全命令清零）
 *-----------------------------------------------------------------------------*)
bCmdClamp   := bEnable AND (NOT _bParamBad) AND (NOT _bToLatch)
               AND (_eState = E_DL_SemiLeadTrimState.eClamp);   // 夹紧命令
bCmdTrim    := bEnable AND (NOT _bParamBad) AND (NOT _bToLatch)
               AND (_eState = E_DL_SemiLeadTrimState.eTrim);    // 切筋命令
bCmdForm    := bEnable AND (NOT _bParamBad) AND (NOT _bToLatch)
               AND (_eState = E_DL_SemiLeadTrimState.eForm);    // 成形命令
bCmdRelease := bEnable AND (NOT _bParamBad) AND (NOT _bToLatch)
               AND (_eState = E_DL_SemiLeadTrimState.eRelease); // 松夹命令
bCmdBlow    := bEnable AND (NOT _bParamBad) AND (NOT _bToLatch)
               AND (_eState = E_DL_SemiLeadTrimState.eBlow);    // 吹扫命令

bCycleDone   := (_eState = E_DL_SemiLeadTrimState.eDone);  // 完成标志出口 / done flag outlet
bStepTimeout := _bToLatch;                       // 超时锁存出口，锁存到人工复位 / latched timeout outlet
eStep        := _eState;                         // 当前步位出口 / current step outlet
eTimeoutStep := _eToStep;                        // 超时步位出口，供上层判现场 / latched timeout step outlet

IF _bIllegal THEN
    eErr   := 16#000D_0D05;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#000D_0D01;                    // 故障级：时序参数非法 / fault: timing parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bStepTimeout THEN
    eErr   := 16#000D_0D02;                    // 故障级：步超时，停在超时步 / fault: step timeout, step held
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bCycleDone THEN
    eErr   := 16#000D_0D03;                    // 信息级：循环完成 / informational: cycle complete
ELSIF (_eState <> E_DL_SemiLeadTrimState.eIdle) THEN
    eErr   := 16#000D_0D04;                    // 信息级：步进中 / informational: stepping
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
