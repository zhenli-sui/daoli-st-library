TYPE E_DL_R97_RetryLimSt :
(
    eR97RtlIdle := 0,   // 未使能 / disabled
    eR97RtlAllow := 10,   // 允许重启 / restart allowed
    eR97RtlLocked := 20,   // 闭锁 / locked out
    eR97RtlFault := 90   // 故障锁存相 / fault latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_RestartAttemptLimiter
VAR_INPUT
    bEnable : BOOL := FALSE;   // 使能 [-] / enable
    bReset : BOOL := FALSE;   // 复位：清计数、闭锁与定时器许可 [-] / reset
    bAttempt : BOOL := FALSE;   // 一次重启尝试脉冲 [-] / restart attempt pulse
    fMaxCnt : REAL := 3.0;   // 窗口内允许次数 [次] / allowed attempts per window
    tWindow : TIME := T#10M;   // 统计窗口时长 / statistical window
END_VAR
VAR_OUTPUT
    xAllow : BOOL;   // 允许重启 / restart allowed
    nUsed : INT;   // 窗口内已用次数 / attempts used in window
    fRemainSec : REAL;   // 窗口剩余时长 [s] / remaining window time [s]
    uCause : UINT;   // 成因码 / cause code
    xValid : BOOL;   // 输出有效性 / output validity
END_VAR
VAR CONSTANT
    cNone : UINT := 0;   // 无成因 / no cause
    cNonFin : UINT := 1;   // 非有限值 / non-finite value
    cDom : UINT := 2;   // 组态越域 / domain violation
    cMsPerSec : REAL := 1000.0;   // 1 s = 1000 ms / millisecond per second
END_VAR
VAR
    _eState : E_DL_R97_RetryLimSt := eR97RtlIdle;   // 当前相 [-]/ current state
    _bFault : BOOL := FALSE;   // 故障锁存位 [-]/ fault latch
    _nUsed : INT := 0;   // 窗口内已用次数 [-]/ used attempts in window
    _bLocked : BOOL := FALSE;   // 闭锁锁存 [-]/ lockout latch
    _fRemainSec : REAL := 0.0;   // 窗口剩余秒 [s]/ remaining window seconds
    _bArmTmr : BOOL := FALSE;   // 窗口定时器许可位 [-]/ window timer arming bit
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
    rTrigAtt : R_TRIG;   // 上升沿触发器实例 / rising-edge trigger instance
    rTrigWin : R_TRIG;   // 窗口到期沿触发器实例（B-2：沿单拍清计数，禁 Q 保持期逐拍清）/ window-expiry rising-edge trigger instance
    tonWin : TON;   // 延时定时器实例 / on-delay timer instance
END_VAR

// ---------- 段1 出口安全预置「R21 / R22」 ----------
    xAllow := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    nUsed := 0;                                     // 计数出口清零 / counter output zeroed
    fRemainSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE
uCause := cNone;                             // 成因预置：无故障 / cause preset none

// ---------- 段2 定时器与沿检测无条件周期刷新「R7 / R18：IN 与许可做与运算」 ----------
rTrigAtt(CLK := bAttempt);                                             // 尝试沿无条件刷新 / unconditional edge
tonWin(IN := _bArmTmr AND bEnable AND (NOT _bFault) AND (NOT tonWin.Q), PT := tWindow);    // 窗口定时器自复位式刷新（R188）/ self-resetting window
rTrigWin(CLK := tonWin.Q);                                             // 窗口到期沿无条件刷新（B-2）/ window expiry edge, unconditional

// ---------- 段3 入参并集非有限双判「R19」 ----------
xFinAll := (fMaxCnt = fMaxCnt) AND ((fMaxCnt - fMaxCnt) = 0.0);
IF NOT xFinAll THEN
    _bFault := TRUE;                         // 非有限即锁存 / latch on non-finite input
    _eState := eR97RtlFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
    xAllow := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    nUsed := 0;   // 故障侧计数出口 / fault-side counter output
    fRemainSec := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid  := FALSE;                        // 有效性置 FALSE / validity FALSE
ELSE
    // ---------- 段4 复位优先：锁存量、相计数与定时器许可一并清零「R20」 ----------
    IF bReset THEN
        _eState := eR97RtlIdle;   // 复位归安全侧 / reset to safe side
        _bFault := FALSE;   // 复位归安全侧 / reset to safe side
        _nUsed := 0;   // 复位归安全侧 / reset to safe side
        _bLocked := FALSE;   // 复位归安全侧 / reset to safe side
        _fRemainSec := 0.0;   // 复位归安全侧 / reset to safe side
        _bArmTmr := FALSE;   // 复位归安全侧 / reset to safe side
    ELSE
        // ---------- 段5 状态机「R6：ENUM + CASE + ELSE 兜底」 ----------
CASE _eState OF
    eR97RtlIdle:
        _bArmTmr := FALSE;                       // 空闲不挂窗口 / window disarmed
        IF bEnable THEN
            _eState := eR97RtlAllow;             // 使能进入允许相 / enable enters allow
        END_IF
    eR97RtlAllow:
        _bArmTmr := TRUE;                        // 武装窗口计时 / arm window
        IF rTrigWin.Q THEN
            _nUsed := 0;                         // 窗口到期沿单拍清计数（B-2：R_TRIG 取沿，禁 Q 保持期逐拍清零）/ one-shot clear on expiry edge
        END_IF
        IF rTrigAtt.Q THEN
            _nUsed := _nUsed + 1;                // 尝试沿计一次 / count one attempt
            IF INT_TO_REAL(_nUsed) > fMaxCnt THEN
                _bLocked := TRUE;                // 超限即闭锁 / over limit locks out
                _eState  := eR97RtlLocked;       // 迁入闭锁相 / enter lockout
            END_IF
        END_IF
    eR97RtlLocked:
        _bArmTmr := TRUE;                        // 闭锁仍计时，为剩余时长显示 / keep timing for display
        _bLocked := TRUE;                        // 闭锁保持 / lockout held
        IF NOT bEnable THEN
            _eState := eR97RtlIdle;              // 撤使能回空闲 / disable returns to idle
        END_IF
    eR97RtlFault:
        _bArmTmr := FALSE;                       // 故障相停表 / timer stopped
        _bLocked := TRUE;                        // 故障侧取闭锁「安全侧」/ safe side locks out
    ELSE
        _bFault := TRUE;                         // 非法相兜底 / illegal state fallback
        uCause  := cDom;                         // 成因落码：非法相／组态越域 / cause recorded
        _eState := eR97RtlFault;                 // 迁入故障相 / enter fault
END_CASE;
_fRemainSec := DINT_TO_REAL(TIME_TO_DINT(tWindow)) / cMsPerSec;   // 窗口标称剩余秒 / nominal remaining
IF tonWin.ET > T#0S THEN
    _fRemainSec := _fRemainSec - (DINT_TO_REAL(TIME_TO_DINT(tonWin.ET)) / cMsPerSec);  // 扣已用时长
END_IF
    END_IF
END_IF

// ---------- 段6 中间量与出口并集复检「R19 三集合」 ----------
xMidFin := (_fRemainSec = _fRemainSec) AND ((_fRemainSec - _fRemainSec) = 0.0);  // 中间量并集 / intermediate set
IF NOT xMidFin THEN
    _bFault := TRUE;                         // 中间量非有限亦锁存 / latch on non-finite intermediate
    _eState := eR97RtlFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
END_IF

// ---------- 段7 出口唯一最终裁决「R22 / R23」 ----------
IF _bFault OR (NOT bEnable) THEN
    xAllow := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    nUsed := 0;   // 故障侧计数出口 / fault-side counter output
    fRemainSec := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid := FALSE;                         // 故障或未使能：输出安全侧 / fault or disabled: safe side
ELSE
    xValid := TRUE;                          // 正常：出口取内部结果 / normal: map internal results
xAllow     := (_eState = eR97RtlAllow) AND (INT_TO_REAL(_nUsed) <= fMaxCnt);  // 允许判据
nUsed      := _nUsed;                        // 已用次数输出 / used count output
fRemainSec := _fRemainSec;                   // 窗口剩余秒输出 [s] / remaining seconds
uCause     := cNone;                         // 无故障成因 / no fault cause
END_IF
END_FUNCTION_BLOCK
