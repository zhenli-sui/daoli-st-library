TYPE E_DL_R97_ColdStartSt :
(
    eR97CstIdle := 0,   // 未使能 / disabled
    eR97CstEval := 10,   // 首扫判别 / first-scan evaluation
    eR97CstRun := 20,   // 判别完成常驻 / evaluation done
    eR97CstFault := 90   // 故障锁存相 / fault latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_ColdStartDetect
VAR_INPUT
    bEnable : BOOL := FALSE;   // 使能 [-] / enable
    bReset : BOOL := FALSE;   // 复位：清判别结果与计数 [-] / reset
    bMarkerOk : BOOL := FALSE;   // 保持区标记有效 [-] / retentive marker valid
    fRunHours : REAL := 0.0;   // 累计运行小时 [h] / accumulated run hours [h]
    fMaxHours : REAL := 100000.0;   // 运行小时可表上限 [h] / run-hour ceiling [h]
END_VAR
VAR_OUTPUT
    xColdStart : BOOL;   // 冷启动标志 / cold start flag
    xWarmStart : BOOL;   // 热启动标志 / warm start flag
    nStartCnt : INT;   // 启动计数 / start counter
    uCause : UINT;   // 成因码 / cause code
    xValid : BOOL;   // 输出有效性 / output validity
END_VAR
VAR CONSTANT
    cNone : UINT := 0;   // 无成因 / no cause
    cNonFin : UINT := 1;   // 非有限值 / non-finite value
    cDom : UINT := 2;   // 组态越域 / domain violation
    cCold : UINT := 3;   // 冷启动判定 / cold start judged
END_VAR
VAR
    _eState : E_DL_R97_ColdStartSt := eR97CstIdle;   // 当前相 [-]/ current state
    _bFault : BOOL := FALSE;   // 故障锁存位 [-]/ fault latch
    _bCold : BOOL := FALSE;   // 冷启动锁存结果 [-]/ cold start latched result
    _bWarm : BOOL := FALSE;   // 热启动锁存结果 [-]/ warm start latched result
    _nStartCnt : INT := 0;   // 启动计数 [-]/ start counter
    _bFirstScan : BOOL := TRUE;   // 首扫标志 [-]/ first-scan flag
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口安全预置「R21 / R22」 ----------
    xColdStart := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xWarmStart := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    nStartCnt := 0;                                     // 计数出口清零 / counter output zeroed
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE
uCause := cNone;                             // 成因预置：无故障 / cause preset none

// ---------- 段2 定时器与沿检测无条件周期刷新「R7 / R18：IN 与许可做与运算」 ----------
// 本件不含 TON 或 R_TRIG 实例，段2 依设计空置 / no timer instance in this POU, section 2 intentionally empty

// ---------- 段3 入参并集非有限双判「R19」 ----------
xFinAll := (fRunHours = fRunHours) AND ((fRunHours - fRunHours) = 0.0) AND (fMaxHours = fMaxHours) AND ((fMaxHours - fMaxHours) = 0.0);
IF NOT xFinAll THEN
    _bFault := TRUE;                         // 非有限即锁存 / latch on non-finite input
    _eState := eR97CstFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
    xColdStart := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xWarmStart := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    nStartCnt := 0;   // 故障侧计数出口 / fault-side counter output
    xValid  := FALSE;                        // 有效性置 FALSE / validity FALSE
ELSE
    // ---------- 段4 复位优先：锁存量、相计数与定时器许可一并清零「R20」 ----------
    IF bReset THEN
        _eState := eR97CstIdle;   // 复位归安全侧 / reset to safe side
        _bFault := FALSE;   // 复位归安全侧 / reset to safe side
        _bCold := FALSE;   // 复位归安全侧 / reset to safe side
        _bWarm := FALSE;   // 复位归安全侧 / reset to safe side
        _nStartCnt := 0;   // 复位归安全侧 / reset to safe side
        _bFirstScan := TRUE;   // 复位归安全侧 / reset to safe side
    ELSE
        // ---------- 段5 状态机「R6：ENUM + CASE + ELSE 兜底」 ----------
CASE _eState OF
    eR97CstIdle:
        IF bEnable THEN
            _eState := eR97CstEval;              // 使能进入判别相 / enable enters evaluation
        END_IF
    eR97CstEval:
        _bCold := (NOT bMarkerOk) OR (fRunHours <= 0.0) OR _bFirstScan;  // 冷启动判据三条取或
        _bWarm := NOT _bCold;                                            // 热启动为冷启动之补
        _nStartCnt := _nStartCnt + 1;            // 启动计数加一 / start counted
        _bFirstScan := FALSE;                    // 首扫标志撤除 / first-scan flag cleared
        _eState := eR97CstRun;                   // 判别完成迁常驻相 / evaluation done
    eR97CstRun:
        IF NOT bEnable THEN
            _eState := eR97CstIdle;              // 撤使能回空闲 / disable returns to idle
        END_IF
    eR97CstFault:
        _bCold := TRUE;                          // 故障侧按冷启动处理「安全侧」/ safe side assumes cold
        _bWarm := FALSE;                         // 热启动标志撤除 / warm flag cleared
    ELSE
        _bFault := TRUE;                         // 非法相兜底 / illegal state fallback
        uCause  := cDom;                         // 成因落码：非法相／组态越域 / cause recorded
        _eState := eR97CstFault;                 // 迁入故障相 / enter fault
END_CASE;
    END_IF
END_IF

// ---------- 段6 中间量与出口并集复检「R19 三集合」 ----------
xMidFin := (fRunHours = fRunHours) AND ((fRunHours - fRunHours) = 0.0);  // 出口量复检 / exit re-check
IF NOT xMidFin THEN
    _bFault := TRUE;                         // 中间量非有限亦锁存 / latch on non-finite intermediate
    _eState := eR97CstFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
END_IF

// ---------- 段7 出口唯一最终裁决「R22 / R23」 ----------
IF _bFault OR (NOT bEnable) THEN
    xColdStart := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xWarmStart := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    nStartCnt := 0;   // 故障侧计数出口 / fault-side counter output
    xValid := FALSE;                         // 故障或未使能：输出安全侧 / fault or disabled: safe side
ELSE
    xValid := TRUE;                          // 正常：出口取内部结果 / normal: map internal results
xColdStart := _bCold;                       // 冷启动输出 / cold start output
xWarmStart := _bWarm;                       // 热启动输出 / warm start output
nStartCnt  := _nStartCnt;                   // 启动计数输出 / start count output
uCause     := cNone;                        // 无故障成因 / no fault cause
END_IF
END_FUNCTION_BLOCK
