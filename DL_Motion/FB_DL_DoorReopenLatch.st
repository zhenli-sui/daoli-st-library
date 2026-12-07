TYPE E_DL_R97_DoorReopenSt :
(
    eR97DrpIdle := 0,   // 未使能 / disabled
    eR97DrpClose := 10,   // 关门监视 / closing watch
    eR97DrpReopen := 20,   // 开门请求锁存 / reopen latched
    eR97DrpWait := 30,   // 重试等待 / retry wait
    eR97DrpFault := 90   // 故障锁存相 / fault latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_DoorReopenLatch
VAR_INPUT
    bEnable : BOOL := FALSE;   // 使能 [-] / enable
    bReset : BOOL := FALSE;   // 复位：清锁存、重试计数与定时器许可 [-] / reset
    bObstruct : BOOL := FALSE;   // 关门遇阻信号 [-] / obstruction during closing
    bDoorClosed : BOOL := FALSE;   // 门完全关闭到位 [-] / door fully closed
    fGapMm : REAL := 0.0;   // 门缝间隙 [mm] / door gap [mm]
    nMaxRetry : INT := 3;   // 最大重试次数 [次] / maximum retry count
    tRetry : TIME := T#2S;   // 重试间隔 / retry interval
END_VAR
VAR_OUTPUT
    xReopenReq : BOOL;   // 开门请求输出「锁存」/ reopen request (latched)
    nRetryCnt : INT;   // 已重试次数 / retry count
    uCause : UINT;   // 成因码 / cause code
    xValid : BOOL;   // 输出有效性 / output validity
END_VAR
VAR CONSTANT
    cNone : UINT := 0;   // 无成因 / no cause
    cNonFin : UINT := 1;   // 非有限值 / non-finite value
    cDom : UINT := 2;   // 组态越域 / domain violation
    cGapMax : REAL := 50.0;   // 门缝合理上限 [mm] / plausible gap ceiling [mm]
END_VAR
VAR
    _eState : E_DL_R97_DoorReopenSt := eR97DrpIdle;   // 当前相 [-]/ current state
    _bFault : BOOL := FALSE;   // 故障锁存位 [-]/ fault latch
    _bReopen : BOOL := FALSE;   // 开门请求锁存 [-]/ reopen request latch
    _nRetry : INT := 0;   // 重试相计数 [-]/ retry phase counter
    _bArmTmr : BOOL := FALSE;   // 重试定时器许可位 [-]/ retry timer arming bit
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
    rTrigObs : R_TRIG;   // 上升沿触发器实例 / rising-edge trigger instance
    rTrigClr : R_TRIG;   // 上升沿触发器实例 / rising-edge trigger instance
    tonRetry : TON;   // 延时定时器实例 / on-delay timer instance
    tonWait : TON;   // 等待相超时定时器实例（M-7 第二出口）/ wait-phase timeout timer instance
END_VAR

// ---------- 段1 出口安全预置「R21 / R22」 ----------
    xReopenReq := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    nRetryCnt := 0;                                     // 计数出口清零 / counter output zeroed
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE
uCause := cNone;                             // 成因预置：无故障 / cause preset none

// ---------- 段2 定时器与沿检测无条件周期刷新「R7 / R18：IN 与许可做与运算」 ----------
rTrigObs(CLK := bObstruct);                                      // 遇阻沿无条件刷新 / unconditional edge
rTrigClr(CLK := bReset);                                          // 复位沿无条件刷新 / unconditional edge
tonRetry(IN := _bArmTmr AND bEnable AND (NOT _bFault), PT := tRetry);  // 重试定时器无条件刷新 / unconditional
tonWait(IN := bEnable AND (NOT _bFault) AND (_eState = eR97DrpWait), PT := tRetry);  // 等待相超时（按相自复位，不串 _bArmTmr）/ wait timeout, phase-driven

// ---------- 段3 入参并集非有限双判「R19」 ----------
xFinAll := (fGapMm = fGapMm) AND ((fGapMm - fGapMm) = 0.0);
IF NOT xFinAll THEN
    _bFault := TRUE;                         // 非有限即锁存 / latch on non-finite input
    _eState := eR97DrpFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
    xReopenReq := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    nRetryCnt := 0;   // 故障侧计数出口 / fault-side counter output
    xValid  := FALSE;                        // 有效性置 FALSE / validity FALSE
ELSE
    // ---------- 段4 复位优先：锁存量、相计数与定时器许可一并清零「R20」 ----------
    IF bReset THEN
        _eState := eR97DrpIdle;   // 复位归安全侧 / reset to safe side
        _bFault := FALSE;   // 复位归安全侧 / reset to safe side
        _bReopen := FALSE;   // 复位归安全侧 / reset to safe side
        _nRetry := 0;   // 复位归安全侧 / reset to safe side
        _bArmTmr := FALSE;   // 复位归安全侧 / reset to safe side
    ELSE
        // ---------- 段4b 组态域闸「R151 / N-15：重试上限须 >= 1，越域落 cDom」 ----------
        IF nMaxRetry < 1 THEN
            _bFault := TRUE;                     // 组态越域即锁存 / latch on domain violation
            uCause  := cDom;                     // 成因落码：重试上限越域 / cause retry limit out of domain
            _eState := eR97DrpFault;             // 迁入故障相 / enter fault
        END_IF
        // ---------- 段5 状态机「R6：ENUM + CASE + ELSE 兜底」 ----------
CASE _eState OF
    eR97DrpIdle:
        _bArmTmr := FALSE;                       // 空闲不挂定时器 / timer disarmed
        IF bEnable THEN
            _eState := eR97DrpClose;             // 使能进入关门监视 / enable enters closing watch
        END_IF
    eR97DrpClose:
        _bArmTmr := FALSE;                       // 监视相不计时 / no timing while watching
        IF rTrigObs.Q THEN
            _bReopen := TRUE;                    // 遇阻沿锁存开门请求 / latch reopen on obstruction edge
            _eState  := eR97DrpReopen;           // 迁入开门请求相 / enter reopen
        ELSIF bDoorClosed THEN
            _nRetry := 0;                        // 关到位清重试计数 / closed clears retry count
        END_IF
    eR97DrpReopen:
        _bReopen := TRUE;                        // 请求保持至复位 / request held until reset
        _bArmTmr := TRUE;                        // 武装重试定时器 / arm retry timer
        IF tonRetry.Q THEN
            _nRetry := _nRetry + 1;              // 到时计一次重试 / count one retry
            IF _nRetry > nMaxRetry THEN
                _bFault := TRUE;                 // 超重试上限锁存故障 / retry over limit latches fault
                uCause  := cDom;                 // 成因落码：重试次数越域 / cause retry count exceeded
                _eState := eR97DrpFault;         // 迁入故障相 / enter fault
            ELSE
                _eState := eR97DrpWait;          // 未超限迁等待相 / under limit waits
            END_IF
        END_IF
    eR97DrpWait:
        _bArmTmr := FALSE;                       // 等待相不计重试窗，超时由 tonWait 承担 / wait timeout handled by tonWait
        IF NOT bObstruct THEN
            _eState := eR97DrpClose;             // 障碍消失回关门监视 / obstacle gone resumes watch
        ELSIF bDoorClosed AND (fGapMm <= cGapMax) THEN
            _eState := eR97DrpClose;             // 第二退出边：门已关闭且门缝合规（N-5 接入 fGapMm），障碍判据失效即退出 / second exit: door closed with valid gap
        ELSIF tonWait.Q THEN
            _nRetry := _nRetry + 1;              // 等待超时计一次重试 / count one retry on wait timeout
            IF _nRetry > nMaxRetry THEN
                _bFault := TRUE;                 // 超重试上限锁存故障（R24 第二出口）/ retry over limit latches fault
                uCause  := cDom;                 // 成因落码：重试次数越域 / cause retry count exceeded
                _eState := eR97DrpFault;         // 迁入故障相 / enter fault
            ELSE
                _eState := eR97DrpReopen;        // 未超限回重试相 / retry again
            END_IF
        END_IF
    eR97DrpFault:
        _bArmTmr := FALSE;                       // 故障相停表 / timer stopped in fault
        _bReopen := TRUE;                        // 故障仍保持开门请求「安全侧」/ safe side keeps reopen
    ELSE
        _bFault := TRUE;                         // 非法相兜底 / illegal state fallback
        uCause  := cDom;                         // 成因落码：非法相／组态越域 / cause recorded
        _eState := eR97DrpFault;                 // 迁入故障相 / enter fault
END_CASE;
    END_IF
END_IF

// ---------- 段6 中间量与出口并集复检「R19 三集合」 ----------
xMidFin := (fGapMm = fGapMm) AND ((fGapMm - fGapMm) = 0.0) AND (fGapMm <= cGapMax);  // 出口量复检 / exit check
IF NOT xMidFin THEN
    _bFault := TRUE;                         // 中间量非有限亦锁存 / latch on non-finite intermediate
    _eState := eR97DrpFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
END_IF

// ---------- 段7 出口唯一最终裁决「R22 / R23」 ----------
IF _bFault OR (NOT bEnable) THEN
    xReopenReq := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    nRetryCnt := 0;   // 故障侧计数出口 / fault-side counter output
    xValid := FALSE;                         // 故障或未使能：输出安全侧 / fault or disabled: safe side
ELSE
    xValid := TRUE;                          // 正常：出口取内部结果 / normal: map internal results
xReopenReq := _bReopen;                     // 开门请求输出 / reopen request output
nRetryCnt  := _nRetry;                       // 重试次数输出 / retry count output
uCause     := cNone;                         // 无故障成因 / no fault cause
END_IF
END_FUNCTION_BLOCK
