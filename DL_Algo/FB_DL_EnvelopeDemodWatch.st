TYPE E_DL_R97_EnvWatchSt :
(
    eR97EnvIdle := 0,   // 未使能 / disabled
    eR97EnvTrack := 10,   // 包络跟随 / envelope tracking
    eR97EnvAlarm := 20,   // 阈值超限报警 / threshold alarm
    eR97EnvFault := 90   // 故障锁存相 / fault latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_EnvelopeDemodWatch
VAR_INPUT
    bEnable : BOOL := FALSE;   // 使能 [-] / enable
    bReset : BOOL := FALSE;   // 复位：清包络、相计数与报警锁存 [-] / reset
    fRaw : REAL := 0.0;   // 原始振动信号 [µm] / raw vibration signal [µm]
    fAlpha : REAL := 0.2;   // 包络滤波系数，域 (0, 1] [-] / envelope filter weight
    fThrUm : REAL := 0.0;   // 报警阈值 [µm] / alarm threshold [µm]
    tDbnc : TIME := T#500MS;   // 报警去抖时间 / alarm debounce time
END_VAR
VAR_OUTPUT
    fEnvUm : REAL;   // 包络幅值 [µm] / envelope amplitude [µm]
    xAlarm : BOOL;   // 报警输出「去抖后」/ debounced alarm
    uCause : UINT;   // 成因码 / cause code
    xValid : BOOL;   // 输出有效性 / output validity
END_VAR
VAR CONSTANT
    cNone : UINT := 0;   // 无成因 / no cause
    cNonFin : UINT := 1;   // 非有限值 / non-finite value
    cDom : UINT := 2;   // 组态越域 / domain violation
    cAlphaMax : REAL := 1.0;   // 包络系数上限 / envelope weight ceiling
    cEnvMax : REAL := 1000000.0;   // 包络幅值可表上限 [µm] / envelope representable ceiling
END_VAR
VAR
    _eState : E_DL_R97_EnvWatchSt := eR97EnvIdle;   // 当前相 [-]/ current state
    _bFault : BOOL := FALSE;   // 故障锁存位 [-]/ fault latch
    _bEnvInit : BOOL := FALSE;   // 包络首拍初始化标志 [-]/ envelope first-scan flag
    _fEnv : REAL := 0.0;   // 包络保持槽 [µm]/ envelope holding slot
    _uTripCnt : UINT := 0;   // 超限去抖计数 [-]/ debounce trip counter
    _bArmTmr : BOOL := FALSE;   // 去抖定时器许可位 [-]/ debounce timer arming bit
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
    tonDb : TON;   // 延时定时器实例 / on-delay timer instance
END_VAR

// ---------- 段1 出口安全预置「R21 / R22」 ----------
    fEnvUm := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xAlarm := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE
uCause := cNone;                             // 成因预置：无故障 / cause preset none

// ---------- 段2 定时器与沿检测无条件周期刷新「R7 / R18：IN 与许可做与运算」 ----------
tonDb(IN := _bArmTmr AND bEnable AND (NOT _bFault), PT := tDbnc);  // 去抖定时器无条件刷新 / unconditional

// ---------- 段3 入参并集非有限双判「R19」 ----------
xFinAll := (fRaw = fRaw) AND ((fRaw - fRaw) = 0.0) AND (fAlpha = fAlpha) AND ((fAlpha - fAlpha) = 0.0) AND (fThrUm = fThrUm) AND ((fThrUm - fThrUm) = 0.0);
IF NOT xFinAll THEN
    _bFault := TRUE;                         // 非有限即锁存 / latch on non-finite input
    _eState := eR97EnvFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
    fEnvUm := 0.0;   // 故障侧实值出口 / fault-side real output
    xAlarm := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xValid  := FALSE;                        // 有效性置 FALSE / validity FALSE
ELSE
    // ---------- 段4 复位优先：锁存量、相计数与定时器许可一并清零「R20」 ----------
    IF bReset THEN
        _eState := eR97EnvIdle;   // 复位归安全侧 / reset to safe side
        _bFault := FALSE;   // 复位归安全侧 / reset to safe side
        _bEnvInit := FALSE;   // 复位归安全侧 / reset to safe side
        _fEnv := 0.0;   // 复位归安全侧 / reset to safe side
        _uTripCnt := 0;   // 复位归安全侧 / reset to safe side
        _bArmTmr := FALSE;   // 复位归安全侧 / reset to safe side
    ELSE
        // ---------- 段4b 滤波系数域闸「R151 / 越域落 cDom」 ----------
        IF (fAlpha <= 0.0) OR (fAlpha > cAlphaMax) THEN
            _bFault := TRUE;                     // 组态越域即锁存 / latch on domain violation
            _eState := eR97EnvFault;             // 迁入故障相 / enter fault state
            uCause  := cDom;                     // 成因落码：滤波系数越域 / cause domain violation
        END_IF
        // ---------- 段4c 包络一阶低通「R97-B1：每周期必写 _fEnv」 ----------
        // 首拍以实测绝对值预置，其后一阶低通跟随；与相无关，故置于 CASE 之外
        IF NOT _bEnvInit THEN
            _fEnv := ABS(fRaw);                  // 首拍包络取输入绝对值 [µm] / first-scan envelope preset
            _bEnvInit := TRUE;                   // 首拍标志置位 / first-scan flag set
        ELSE
            _fEnv := (fAlpha * ABS(fRaw)) + ((1.0 - fAlpha) * _fEnv);  // 包络低通 [µm] / envelope low-pass
        END_IF
        // ---------- 段5 状态机「R6：ENUM + CASE + ELSE 兜底」 ----------
CASE _eState OF
    eR97EnvIdle:
        _bArmTmr := FALSE;                       // 空闲不挂定时器 / no debounce in idle
        IF bEnable THEN
            _eState := eR97EnvTrack;             // 使能沿迁入跟随相 / enable enters tracking
        END_IF
    eR97EnvTrack:
        _bArmTmr := (_fEnv > fThrUm);            // 超阈值才武装去抖 / arm only above threshold
        IF tonDb.Q THEN
            _uTripCnt := _uTripCnt + 1;          // 去抖到时计一次 / count debounced trip
            _eState := eR97EnvAlarm;             // 迁入报警相 / enter alarm
        END_IF
    eR97EnvAlarm:
        _bArmTmr := FALSE;                       // 报警相不重复计时 / no re-timing in alarm
        IF (_fEnv < fThrUm) THEN
            _eState := eR97EnvTrack;             // 回落即退出报警 / fall below exits alarm
        END_IF
    ELSE
        _bFault := TRUE;                         // 非法相兜底 / illegal state fallback
        uCause  := cDom;                         // 成因落码：非法相／组态越域 / cause recorded
        _eState := eR97EnvFault;                 // 迁入故障相 / enter fault
END_CASE;
    END_IF
END_IF

// ---------- 段6 中间量与出口并集复检「R19 三集合」 ----------
xMidFin := (_fEnv = _fEnv) AND ((_fEnv - _fEnv) = 0.0) AND (_fEnv <= cEnvMax);  // 中间量并集 / intermediate set
IF NOT xMidFin THEN
    _bFault := TRUE;                         // 中间量非有限亦锁存 / latch on non-finite intermediate
    _eState := eR97EnvFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
END_IF

// ---------- 段7 出口唯一最终裁决「R22 / R23」 ----------
IF _bFault OR (NOT bEnable) THEN
    fEnvUm := 0.0;   // 故障侧实值出口 / fault-side real output
    xAlarm := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xValid := FALSE;                         // 故障或未使能：输出安全侧 / fault or disabled: safe side
ELSE
    xValid := TRUE;                          // 正常：出口取内部结果 / normal: map internal results
fEnvUm  := _fEnv;                           // 包络幅值出口 [µm] / envelope output
xAlarm  := (_eState = eR97EnvAlarm);         // 报警相即报警输出 / alarm in alarm state
uCause  := cNone;                            // 无故障成因 / no fault cause
END_IF
END_FUNCTION_BLOCK
