TYPE E_DL_R97_PermitRevSt :
(
    eR97PrgIdle := 0,   // 未使能 / disabled
    eR97PrgGrant := 10,   // 许可放行 / permit granted
    eR97PrgWait := 20,   // 撤销后等待恢复 / waiting for restore
    eR97PrgRevoked := 30,   // 许可撤销锁存 / revoke latched
    eR97PrgFault := 90   // 故障锁存相 / fault latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_PermitRevokeGuard
VAR_INPUT
    bEnable : BOOL := FALSE;   // 使能 [-] / enable
    bReset : BOOL := FALSE;   // 复位：清撤销锁存与定时器许可 [-] / reset
    bPermit : BOOL := FALSE;   // 许可链原始信号 [-] / raw permit chain signal
    fStableSec : REAL := 3.0;   // 恢复稳定要求 [s] / required stable time [s]
    tStable : TIME := T#3S;   // 恢复确认定时 / restore confirmation timer
END_VAR
VAR_OUTPUT
    xGranted : BOOL;   // 许可放行 / permit granted
    xRevoked : BOOL;   // 许可撤销锁存 / revoke latched
    fHeldSec : REAL;   // 撤销已保持时长 [s] / revoke held time [s]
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
    _eState : E_DL_R97_PermitRevSt := eR97PrgIdle;   // 当前相 [-]/ current state
    _bFault : BOOL := FALSE;   // 故障锁存位 [-]/ fault latch
    _bRevoked : BOOL := FALSE;   // 撤销锁存 [-]/ revoke latch
    _fHeld : REAL := 0.0;   // 撤销保持时长 [s]/ revoke held seconds
    _bArmTmr : BOOL := FALSE;   // 恢复定时器许可位 [-]/ restore timer arming bit
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
    tonStab : TON;   // 延时定时器实例 / on-delay timer instance
    tonHold : TON;   // 撤销保持时长计时实例（单时间源）/ held-time timer instance
END_VAR

// ---------- 段1 出口安全预置「R21 / R22」 ----------
    xGranted := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xRevoked := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    fHeldSec := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE
uCause := cNone;                             // 成因预置：无故障 / cause preset none

// ---------- 段2 定时器与沿检测无条件周期刷新「R7 / R18：IN 与许可做与运算」 ----------
tonStab(IN := _bArmTmr AND bEnable AND (NOT _bFault) AND (_eState = eR97PrgWait), PT := tStable); // 恢复确认定时
tonHold(IN := _bArmTmr AND bEnable AND (NOT _bFault) AND (_eState = eR97PrgRevoked), PT := T#24H); // 保持时长计时「M-10 单时间源」/ held-time timing, single time source

// ---------- 段3 入参并集非有限双判「R19」 ----------
xFinAll := (fStableSec = fStableSec) AND ((fStableSec - fStableSec) = 0.0);
IF NOT xFinAll THEN
    _bFault := TRUE;                         // 非有限即锁存 / latch on non-finite input
    _eState := eR97PrgFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
    xGranted := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xRevoked := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    fHeldSec := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid  := FALSE;                        // 有效性置 FALSE / validity FALSE
ELSE
    // ---------- 段4 复位优先：锁存量、相计数与定时器许可一并清零「R20」 ----------
    IF bReset THEN
        _eState := eR97PrgIdle;   // 复位归安全侧 / reset to safe side
        _bFault := FALSE;   // 复位归安全侧 / reset to safe side
        _bRevoked := FALSE;   // 复位归安全侧 / reset to safe side
        _fHeld := 0.0;   // 复位归安全侧 / reset to safe side
        _bArmTmr := FALSE;   // 复位归安全侧 / reset to safe side
    ELSE
        // ---------- 段5 状态机「R6：ENUM + CASE + ELSE 兜底」 ----------
CASE _eState OF
    eR97PrgIdle:
        _bArmTmr := FALSE;                       // 空闲不挂定时器 / timer disarmed
        IF bEnable THEN
            IF bPermit THEN
                _eState := eR97PrgGrant;         // 许可在即放行 / permit present grants
            ELSE
                _eState := eR97PrgRevoked;       // 许可缺失即撤销 / missing permit revokes
            END_IF
        END_IF
    eR97PrgGrant:
        _bArmTmr := FALSE;                       // 放行相不挂恢复定时 / no restore timing
        _bRevoked := FALSE;                      // 撤销锁存清除 / revoke cleared
        _fHeld := 0.0;                           // 保持时长清零 / held seconds zeroed
        IF NOT bPermit THEN
            _bRevoked := TRUE;                   // 许可丢失立即锁存撤销 / permit loss latches revoke
            _eState := eR97PrgRevoked;           // 迁入撤销相 / enter revoke
        END_IF
    eR97PrgWait:
        _bArmTmr := TRUE;                        // 武装恢复确认 / arm restore confirmation
        IF NOT bPermit THEN
            _bRevoked := TRUE;                   // 恢复途中共可再撤销 / revoke may recur
            _eState := eR97PrgRevoked;           // 迁入撤销相 / enter revoke
        ELSIF tonStab.Q THEN
            _bRevoked := FALSE;                  // 稳定到时可放行 / stable long enough
            _eState := eR97PrgGrant;             // 迁回放行相 / back to grant
        END_IF
    eR97PrgRevoked:
        _bArmTmr := TRUE;                        // 武装保持时长计时 / arm held-time timer
        _bRevoked := TRUE;                       // 撤销锁存保持 / revoke held
        _fHeld := DINT_TO_REAL(TIME_TO_DINT(tonHold.ET)) / cMsPerSec;  // 保持时长取定时器 ET（单时间源）/ held seconds from timer ET
        // R100 配比约束：fStableSec 仅为标称秒值 [s]，实际确认门槛由 tStable 提供，二者须一致（tStable ≡ fStableSec × 1 s）；禁用按扫描拍累加
        IF bPermit THEN
            _eState := eR97PrgWait;              // 许可恢复即进入确认 / permit back enters confirm
        END_IF
    eR97PrgFault:
        _bArmTmr := FALSE;                       // 故障相停表 / timer stopped
        _bRevoked := TRUE;                       // 故障侧取撤销「安全侧」/ safe side revoked
    ELSE
        _bFault := TRUE;                         // 非法相兜底 / illegal state fallback
        uCause  := cDom;                         // 成因落码：非法相／组态越域 / cause recorded
        _eState := eR97PrgFault;                 // 迁入故障相 / enter fault
END_CASE;
    END_IF
END_IF

// ---------- 段6 中间量与出口并集复检「R19 三集合」 ----------
xMidFin := (_fHeld = _fHeld) AND ((_fHeld - _fHeld) = 0.0);  // 中间量并集 / intermediate set
IF NOT xMidFin THEN
    _bFault := TRUE;                         // 中间量非有限亦锁存 / latch on non-finite intermediate
    _eState := eR97PrgFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
END_IF

// ---------- 段7 出口唯一最终裁决「R22 / R23」 ----------
IF _bFault OR (NOT bEnable) THEN
    xGranted := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xRevoked := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    fHeldSec := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid := FALSE;                         // 故障或未使能：输出安全侧 / fault or disabled: safe side
ELSE
    xValid := TRUE;                          // 正常：出口取内部结果 / normal: map internal results
xGranted := (_eState = eR97PrgGrant);       // 放行输出 / granted output
xRevoked := _bRevoked;                      // 撤销输出 / revoked output
fHeldSec := _fHeld;                         // 撤销保持时长 [s] / held seconds
uCause   := cNone;                          // 无故障成因 / no fault cause
END_IF
END_FUNCTION_BLOCK
