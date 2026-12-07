TYPE E_DL_R97_ParamChkSt :
(
    eR97PckIdle := 0,   // 未检查 / not checked
    eR97PckChk := 10,   // 检查中 / checking
    eR97PckOk := 20,   // 检查通过 / check passed
    eR97PckBad := 30,   // 参数非法 / parameter invalid
    eR97PckFault := 90   // 故障锁存相 / fault latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_RetentiveParamChk
VAR_INPUT
    bEnable : BOOL := FALSE;   // 使能 [-] / enable
    bReset : BOOL := FALSE;   // 复位：清检查结果与校验和 [-] / reset
    fParamA : REAL := 0.0;   // 参数 A [工程单位] / parameter A
    fParamB : REAL := 0.0;   // 参数 B [工程单位] / parameter B
    fLoLim : REAL := 0.0;   // 量程下限 [工程单位] / lower range limit
    fHiLim : REAL := 100.0;   // 量程上限 [工程单位] / upper range limit
    fExpSum : REAL := 0.0;   // 期望校验和 [-] / expected checksum
END_VAR
VAR_OUTPUT
    xAllOk : BOOL;   // 参数全部合法 / all parameters valid
    xRangeBad : BOOL;   // 存在越量程参数 / range violation present
    fChecksum : REAL;   // 实测校验和 [-] / measured checksum
    uCause : UINT;   // 成因码 / cause code
    xValid : BOOL;   // 输出有效性 / output validity
END_VAR
VAR CONSTANT
    cNone : UINT := 0;   // 无成因 / no cause
    cNonFin : UINT := 1;   // 非有限值 / non-finite value
    cDom : UINT := 2;   // 组态越域 / domain violation
    cRangeBad : UINT := 10;   // 成因码：存在越量程参数 / cause range violation
    cSumBad : UINT := 11;   // 成因码：校验和不符 / cause checksum mismatch
    cSumTol : REAL := 1.0E-3;   // 校验和容差 / checksum tolerance
    cWA : REAL := 1.0;   // 参数 A 校验权重 / checksum weight A
    cWB : REAL := 3.0;   // 参数 B 校验权重 / checksum weight B
END_VAR
VAR
    _eState : E_DL_R97_ParamChkSt := eR97PckIdle;   // 当前相 [-]/ current state
    _bFault : BOOL := FALSE;   // 故障锁存位 [-]/ fault latch
    _fSum : REAL := 0.0;   // 实测校验和保持槽 [-]/ measured checksum holding slot
    _bRangeBad : BOOL := FALSE;   // 越量程锁存 [-]/ range violation latch
    _bSumBad : BOOL := FALSE;   // 校验和不符锁存 [-]/ checksum mismatch latch
    _uBadCause : UINT := 0;   // 非法成因码锁存（R190 归因唯一）/ latched invalid cause code
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
END_VAR

// ---------- 段1 出口安全预置「R21 / R22」 ----------
    xAllOk := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xRangeBad := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    fChecksum := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE
uCause := cNone;                             // 成因预置：无故障 / cause preset none

// ---------- 段2 定时器与沿检测无条件周期刷新「R7 / R18：IN 与许可做与运算」 ----------
// 本件不含 TON 或 R_TRIG 实例，段2 依设计空置 / no timer instance in this POU, section 2 intentionally empty

// ---------- 段3 入参并集非有限双判「R19」 ----------
xFinAll := (fParamA = fParamA) AND ((fParamA - fParamA) = 0.0) AND (fParamB = fParamB) AND ((fParamB - fParamB) = 0.0) AND (fLoLim = fLoLim) AND ((fLoLim - fLoLim) = 0.0) AND (fHiLim = fHiLim) AND ((fHiLim - fHiLim) = 0.0) AND (fExpSum = fExpSum) AND ((fExpSum - fExpSum) = 0.0);
IF NOT xFinAll THEN
    _bFault := TRUE;                         // 非有限即锁存 / latch on non-finite input
    _eState := eR97PckFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
    xAllOk := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xRangeBad := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    fChecksum := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid  := FALSE;                        // 有效性置 FALSE / validity FALSE
ELSE
    // ---------- 段4 复位优先：锁存量、相计数与定时器许可一并清零「R20」 ----------
    IF bReset THEN
        _eState := eR97PckIdle;   // 复位归安全侧 / reset to safe side
        _bFault := FALSE;   // 复位归安全侧 / reset to safe side
        _fSum := 0.0;   // 复位归安全侧 / reset to safe side
        _bRangeBad := FALSE;   // 复位归安全侧 / reset to safe side
        _bSumBad := FALSE;   // 复位归安全侧 / reset to safe side
        _uBadCause := cNone;   // 复位归安全侧 / reset to safe side
    ELSE
        // ---------- 段5 状态机「R6：ENUM + CASE + ELSE 兜底」 ----------
CASE _eState OF
    eR97PckIdle:
        IF bEnable THEN
            _eState := eR97PckChk;               // 使能进入检查相 / enable enters check
        END_IF
    eR97PckChk:
        _fSum := (cWA * fParamA) + (cWB * fParamB);   // 加权校验和 / weighted checksum
        _bRangeBad := (fLoLim >= fHiLim)
                      OR (fParamA < fLoLim) OR (fParamA > fHiLim)
                      OR (fParamB < fLoLim) OR (fParamB > fHiLim);   // 越量程判据
        _bSumBad := (ABS(_fSum - fExpSum) > cSumTol);                  // 校验和不符判据（与越量程分列，R190）
        IF _bRangeBad THEN
            _uBadCause := cRangeBad;             // 成因落码：越量程 / cause range violation
            _eState := eR97PckBad;               // 越量程迁非法相 / range violation
        ELSIF _bSumBad THEN
            _uBadCause := cSumBad;               // 成因落码：校验和不符 / cause checksum mismatch
            _eState := eR97PckBad;               // 校验和不符迁非法相 / checksum mismatch
        ELSE
            _uBadCause := cNone;                 // 通过则清成因 / clear cause on pass
            _eState := eR97PckOk;                // 通过迁正常相 / passed
        END_IF
    eR97PckOk:
        IF NOT bEnable THEN
            _eState := eR97PckIdle;              // 撤使能回空闲 / back to idle
        END_IF
    eR97PckBad:
        IF NOT bEnable THEN
            _eState := eR97PckIdle;              // 撤使能回空闲 / back to idle
        END_IF
    eR97PckFault:
        _bRangeBad := TRUE;                      // 故障相驻留，仅复位可解除 / hold until reset
    ELSE
        _bFault := TRUE;                         // 非法相兜底 / illegal state fallback
        uCause  := cDom;                         // 成因落码：非法相／组态越域 / cause recorded
        _eState := eR97PckFault;                 // 迁入故障相 / enter fault
END_CASE;
    END_IF
END_IF

// ---------- 段6 中间量与出口并集复检「R19 三集合」 ----------
xMidFin := (_fSum = _fSum) AND ((_fSum - _fSum) = 0.0);  // 中间量并集 / intermediate set
IF NOT xMidFin THEN
    _bFault := TRUE;                         // 中间量非有限亦锁存 / latch on non-finite intermediate
    _eState := eR97PckFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
END_IF

// ---------- 段7 出口唯一最终裁决「R22 / R23」 ----------
IF _bFault OR (NOT bEnable) THEN
    xAllOk := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xRangeBad := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    fChecksum := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid := FALSE;                         // 故障或未使能：输出安全侧 / fault or disabled: safe side
ELSE
    xValid := TRUE;                          // 正常：出口取内部结果 / normal: map internal results
xAllOk   := (_eState = eR97PckOk);          // 通过相即全部合法 / valid only in ok state
xRangeBad := _bRangeBad;                    // 越量程标志 / range violation flag
fChecksum := _fSum;                         // 校验和输出 / checksum output
uCause   := _uBadCause;                     // 成因码按 R190 唯一归因输出 / unique-attribution cause output
END_IF
END_FUNCTION_BLOCK
