TYPE E_DL_R97_StartSeqSt :
(
    eR97SsqIdle := 0,   // 空闲 / idle
    eR97SsqPrelube := 10,   // 预润滑 / pre-lube
    eR97SsqArmed := 20,   // 启动允许 / armed
    eR97SsqRun := 30,   // 运行 / running
    eR97SsqFault := 90   // 故障锁存相 / fault latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_StartupSequenceGuard
VAR_INPUT
    bEnable : BOOL := FALSE;   // 使能 [-] / enable
    bReset : BOOL := FALSE;   // 复位：清全部锁存量与定时器许可 [-] / reset
    bPrelubeOk : BOOL := FALSE;   // 预润滑压力到位的原始信号 [-] / pre-lube pressure proven
    bPermitOk : BOOL := FALSE;   // 启动许可链 [-]/ start permit chain
    bStartCmd : BOOL := FALSE;   // 启动命令 [-] / start command
    fOilBar : REAL := 0.0;   // 润滑油压 [bar] / lube oil pressure [bar]
    fOilBarMin : REAL := 1.5;   // 油压下限 [bar] / oil pressure minimum [bar]
    tPrelube : TIME := T#30S;   // 预润滑监督时长 / pre-lube supervision time
END_VAR
VAR_OUTPUT
    xPrelubeOut : BOOL;   // 预润滑输出 / pre-lube output
    xRunPermit : BOOL;   // 运行许可输出 / run permit output
    fOilKpa : REAL;   // 油压 [kPa]，1 bar = 100 kPa / oil pressure in kPa
    uCause : UINT;   // 成因码 / cause code
    xValid : BOOL;   // 输出有效性 / output validity
END_VAR
VAR CONSTANT
    cNone : UINT := 0;   // 无成因 / no cause
    cNonFin : UINT := 1;   // 非有限值 / non-finite value
    cDom : UINT := 2;   // 组态越域 / domain violation
    cTimeout : UINT := 3;   // 成因码：超时 / cause timeout
    cBarToKpa : REAL := 100.0;   // 1 bar = 100 kPa / kilopascal per bar
    cKpaMax : REAL := 25000.0;   // 油压可表上限 [kPa] / pressure representable ceiling [kPa]
    cBarMax : REAL := 250.0;   // 油压可表上限 [bar] / pressure ceiling [bar]
END_VAR
VAR
    _eState : E_DL_R97_StartSeqSt := eR97SsqIdle;   // 当前相 [-]/ current state
    _bFault : BOOL := FALSE;   // 故障锁存位 [-]/ fault latch
    _bPrelube : BOOL := FALSE;   // 内部预润滑指令 [-]/ internal pre-lube command
    _bRunPermit : BOOL := FALSE;   // 内部运行许可 [-]/ internal run permit
    _fOilKpa : REAL := 0.0;   // 内部油压 [kPa]/ internal pressure in kPa
    _bArmTmr : BOOL := FALSE;   // 预润滑定时器许可位 [-]/ pre-lube timer arming bit
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
    tonPre : TON;   // 延时定时器实例 / on-delay timer instance
END_VAR

METHOD PUBLIC ResetDiag : BOOL
VAR_INPUT
    bForce : BOOL;                           // 强制清诊断标志 / force-clear diagnostic flag
END_VAR
    _fOilKpa := 0.0;                         // 油压出口归安全侧 / pressure to safe side
    _bArmTmr := FALSE;                       // 定时器许可撤除 / timer arming cleared
    ResetDiag := bForce;                     // 返回是否已执行 / returns whether executed
END_METHOD

// ---------- 段1 出口安全预置「R21 / R22」 ----------
    xPrelubeOut := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xRunPermit := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    fOilKpa := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE
uCause := cNone;                             // 成因预置：无故障 / cause preset none

// ---------- 段2 定时器与沿检测无条件周期刷新「R7 / R18：IN 与许可做与运算」 ----------
tonPre(IN := _bArmTmr AND bEnable AND (NOT _bFault) AND (_eState = eR97SsqPrelube), PT := tPrelube); // 预润滑计时

// ---------- 段3 入参并集非有限双判「R19」 ----------
xFinAll := (fOilBar = fOilBar) AND ((fOilBar - fOilBar) = 0.0) AND (fOilBarMin = fOilBarMin) AND ((fOilBarMin - fOilBarMin) = 0.0);
IF NOT xFinAll THEN
    _bFault := TRUE;                         // 非有限即锁存 / latch on non-finite input
    _eState := eR97SsqFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
    xPrelubeOut := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xRunPermit := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    fOilKpa := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid  := FALSE;                        // 有效性置 FALSE / validity FALSE
ELSE
    // ---------- 段3b 实值换算「M-6：置于复位判断之外，复位拍亦刷新，杜绝陈旧值配 xValid」 ----------
    _fOilKpa := fOilBar * cBarToKpa;             // 1 bar = 100 kPa 换算 [kPa] / bar to kPa
    // ---------- 段4 复位优先：锁存量、相计数与定时器许可一并清零「R20」 ----------
    IF bReset THEN
        _eState := eR97SsqIdle;   // 复位归安全侧 / reset to safe side
        _bFault := FALSE;   // 复位归安全侧 / reset to safe side
        _bPrelube := FALSE;   // 复位归安全侧 / reset to safe side
        _bRunPermit := FALSE;   // 复位归安全侧 / reset to safe side
        _fOilKpa := 0.0;   // 复位归安全侧 / reset to safe side
        _bArmTmr := FALSE;   // 复位归安全侧 / reset to safe side
    ELSE
        // ---------- 段5 状态机「R6：ENUM + CASE + ELSE 兜底」 ----------
IF (fOilBarMin <= 0.0) OR (fOilBarMin > cBarMax) OR (fOilBar < 0.0) OR (fOilBar > cBarMax) THEN
    _bFault := TRUE;                             // 油压域外即锁存 / pressure out of domain latched
    uCause  := cDom;                             // 成因落码：组态越域 / cause domain violation
    _eState := eR97SsqFault;                     // 迁入故障相 / enter fault
ELSE
    CASE _eState OF
        eR97SsqIdle:
            _bArmTmr    := FALSE;                // 空闲不挂定时器 / timer disarmed
            _bPrelube   := FALSE;                // 撤预润滑 / pre-lube off
            _bRunPermit := FALSE;                // 撤运行许可 / run permit off
            IF bEnable AND (NOT _bFault) THEN
                _eState := eR97SsqPrelube;       // 使能且无故障进入预润滑 / enter pre-lube
            END_IF
        eR97SsqPrelube:
            _bArmTmr    := TRUE;                 // 武装监督定时 / arm supervision
            _bPrelube   := TRUE;                 // 预润滑输出 / pre-lube output
            _bRunPermit := FALSE;                // 未允许运行 / run not permitted yet
            IF (fOilBar >= fOilBarMin) AND bPrelubeOk THEN
                _eState := eR97SsqArmed;         // 压力与信号双到位迁允许相 / both proven
            ELSIF tonPre.Q THEN
                _bFault := TRUE;                 // 预润滑超时锁存 / pre-lube timeout latched
                uCause  := cTimeout;             // 成因落码：预润滑超时 / cause pre-lube timeout
                _eState := eR97SsqFault;         // 迁入故障相 / enter fault
            END_IF
        eR97SsqArmed:
            _bPrelube   := TRUE;                 // 预润滑保持 / pre-lube held
            _bRunPermit := bPermitOk AND (fOilBar >= fOilBarMin);   // 许可与油压双与 / permit and pressure
            IF (NOT _bFault) AND (NOT bEnable) THEN
                _eState := eR97SsqIdle;          // 撤使能回空闲 / disable returns to idle
            ELSIF bStartCmd AND bPermitOk AND (fOilBar >= fOilBarMin) THEN
                _eState := eR97SsqRun;           // 三条件全满足才允许运行 / all three conditions
            END_IF
        eR97SsqRun:
            _bPrelube   := TRUE;                 // 运行期保持预润滑 / pre-lube held while running
            _bRunPermit := TRUE;                 // 运行许可保持 / run permit held
            IF (fOilBar < fOilBarMin) OR (NOT bPermitOk) THEN
                _bFault := TRUE;                 // 运行中油压或许可丧失即锁存 / running loss latched
                uCause  := cDom;                 // 成因落码：运行条件越域 / cause running violation
                _eState := eR97SsqFault;         // 迁入故障相 / enter fault
            ELSIF NOT bEnable THEN
                _eState := eR97SsqIdle;          // 正常停机回空闲 / normal stop returns to idle
            END_IF
        eR97SsqFault:
            _bArmTmr    := FALSE;                // 故障相停表 / timer stopped
            _bPrelube   := FALSE;                // 故障侧撤预润滑 / safe side pre-lube off
            _bRunPermit := FALSE;                // 故障侧撤运行许可 / safe side permit off
        ELSE
            _bFault := TRUE;                     // 非法相兜底 / illegal state fallback
            uCause  := cDom;                     // 成因落码：非法相／组态越域 / cause recorded
            _eState := eR97SsqFault;             // 迁入故障相 / enter fault
    END_CASE;
END_IF
    END_IF
END_IF

// ---------- 段6 中间量与出口并集复检「R19 三集合」 ----------
xMidFin := (_fOilKpa = _fOilKpa) AND ((_fOilKpa - _fOilKpa) = 0.0)
            AND (_fOilKpa <= cKpaMax);       // 中间量与出口并集 / intermediate and exit set
IF NOT xMidFin THEN
    _bFault := TRUE;                         // 中间量非有限亦锁存 / latch on non-finite intermediate
    _eState := eR97SsqFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
END_IF

// ---------- 段7 出口唯一最终裁决「R22 / R23」 ----------
IF _bFault OR (NOT bEnable) THEN
    xPrelubeOut := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xRunPermit := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    fOilKpa := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid := FALSE;                         // 故障或未使能：输出安全侧 / fault or disabled: safe side
ELSE
    xValid := TRUE;                          // 正常：出口取内部结果 / normal: map internal results
xPrelubeOut := _bPrelube;                   // 预润滑输出 / pre-lube output
xRunPermit  := _bRunPermit;                  // 运行许可输出 / run permit output
fOilKpa     := _fOilKpa;                     // 油压输出 [kPa] / pressure output
uCause      := cNone;                        // 无故障成因 / no fault cause
END_IF
END_FUNCTION_BLOCK
