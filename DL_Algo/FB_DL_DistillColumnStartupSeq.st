TYPE E_DL_R97_ColStartSt :
(
    eR97ClsIdle := 0,   // 空闲停车 / idle
    eR97ClsReflux := 10,   // 全回流建立 / total reflux
    eR97ClsStab := 20,   // 稳定判据等待 / stabilising
    eR97ClsProd := 30,   // 切产品 / product draw
    eR97ClsDone := 40,   // 开车完成 / startup complete
    eR97ClsFault := 90   // 故障锁存相 / fault latched
);
END_TYPE

FUNCTION_BLOCK FB_DL_DistillColumnStartupSeq
VAR_INPUT
    bEnable : BOOL := FALSE;   // 使能 [-] / enable
    bReset : BOOL := FALSE;   // 复位：清全部锁存量与定时器许可 [-] / reset
    fDeltaPkpa : REAL := 0.0;   // 塔压降 [kPa] / column pressure drop [kPa]
    fRefluxRatio : REAL := 0.0;   // 实际回流比 [-] / actual reflux ratio
    fTrayTempC : REAL := 0.0;   // 灵敏板温度 [°C] / sensitive tray temperature [°C]
    fTempTargetC : REAL := 0.0;   // 灵敏板温度目标 [°C] / tray temperature target [°C]
    tReflux : TIME := T#10M;   // 全回流建立时长 / total reflux duration
    tStable : TIME := T#5M;   // 稳定保持时长 / stabilisation duration
END_VAR
VAR_OUTPUT
    xTotalReflux : BOOL;   // 全回流指令 / total reflux command
    xDrawProduct : BOOL;   // 采出指令 / product draw command
    fHeatPct : REAL;   // 再沸加热负荷 [%] / reboiler heat duty [%]
    uCause : UINT;   // 成因码 / cause code
    xValid : BOOL;   // 输出有效性 / output validity
END_VAR
VAR CONSTANT
    cNone : UINT := 0;   // 无成因 / no cause
    cNonFin : UINT := 1;   // 非有限值 / non-finite value
    cDom : UINT := 2;   // 组态越域 / domain violation
    cTolC : REAL := 2.0;   // 温度稳定容差 [°C] / temperature stability tolerance [°C]
    cHeatStart : REAL := 60.0;   // 全回流期加热负荷 [%] / heat duty during total reflux [%]
    cHeatProd : REAL := 85.0;   // 采出期加热负荷 [%] / heat duty during product draw [%]
    cHeatMax : REAL := 100.0;   // 加热负荷上限 [%] / heat duty ceiling [%]
END_VAR
VAR
    _eState : E_DL_R97_ColStartSt := eR97ClsIdle;   // 当前相 [-]/ current state
    _bFault : BOOL := FALSE;   // 故障锁存位 [-]/ fault latch
    _bTotReflux : BOOL := FALSE;   // 内部全回流指令 [-]/ internal total reflux
    _bDraw : BOOL := FALSE;   // 内部采出指令 [-]/ internal draw command
    _fHeat : REAL := 0.0;   // 内部加热负荷 [%]/ internal heat duty
    _bArmTmr : BOOL := FALSE;   // 顺序定时器许可位 [-]/ sequence timer arming bit
    xFinAll : BOOL := FALSE;   // 入参并集有限性 / input-union finite flag
    xMidFin : BOOL := FALSE;   // 本拍中间量与出口有限性 / mid and output finite flag
    tonReflux : TON;   // 延时定时器实例 / on-delay timer instance
    tonStable : TON;   // 延时定时器实例 / on-delay timer instance
    tonDraw : TON;   // 延时定时器实例 / on-delay timer instance
END_VAR

METHOD PUBLIC ResetDiag : BOOL
VAR_INPUT
    bForce : BOOL;                           // 强制清诊断标志 / force-clear diagnostic flag
END_VAR
    _fHeat  := 0.0;                          // 加热负荷归安全侧 / heat duty to safe side
    _bDraw  := FALSE;                        // 采出指令归安全侧 / draw to safe side
    ResetDiag := bForce;                     // 返回是否已执行 / returns whether executed
END_METHOD

// ---------- 段1 出口安全预置「R21 / R22」 ----------
    xTotalReflux := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    xDrawProduct := FALSE;                                 // 布尔出口安全预置 / boolean output safe preset
    fHeatPct := 0.0;                                 // 实值出口安全预置 / real output safe preset
    xValid := FALSE;                                 // 有效性预置 FALSE / validity preset FALSE
uCause := cNone;                             // 成因预置：无故障 / cause preset none

// ---------- 段2 定时器与沿检测无条件周期刷新「R7 / R18：IN 与许可做与运算」 ----------
tonReflux(IN := _bArmTmr AND bEnable AND (NOT _bFault) AND (_eState = eR97ClsReflux), PT := tReflux); // 全回流计时
tonStable(IN := _bArmTmr AND bEnable AND (NOT _bFault) AND (_eState = eR97ClsStab), PT := tStable);     // 稳定计时
tonDraw(IN := _bArmTmr AND bEnable AND (NOT _bFault) AND (_eState = eR97ClsProd), PT := tStable);       // 采出计时

// ---------- 段3 入参并集非有限双判「R19」 ----------
xFinAll := (fDeltaPkpa = fDeltaPkpa) AND ((fDeltaPkpa - fDeltaPkpa) = 0.0) AND (fRefluxRatio = fRefluxRatio) AND ((fRefluxRatio - fRefluxRatio) = 0.0) AND (fTrayTempC = fTrayTempC) AND ((fTrayTempC - fTrayTempC) = 0.0) AND (fTempTargetC = fTempTargetC) AND ((fTempTargetC - fTempTargetC) = 0.0);
IF NOT xFinAll THEN
    _bFault := TRUE;                         // 非有限即锁存 / latch on non-finite input
    _eState := eR97ClsFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
    xTotalReflux := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xDrawProduct := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    fHeatPct := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid  := FALSE;                        // 有效性置 FALSE / validity FALSE
ELSE
    // ---------- 段4 复位优先：锁存量、相计数与定时器许可一并清零「R20」 ----------
    IF bReset THEN
        _eState := eR97ClsIdle;   // 复位归安全侧 / reset to safe side
        _bFault := FALSE;   // 复位归安全侧 / reset to safe side
        _bTotReflux := FALSE;   // 复位归安全侧 / reset to safe side
        _bDraw := FALSE;   // 复位归安全侧 / reset to safe side
        _fHeat := 0.0;   // 复位归安全侧 / reset to safe side
        _bArmTmr := FALSE;   // 复位归安全侧 / reset to safe side
    ELSE
        // ---------- 段5 状态机「R6：ENUM + CASE + ELSE 兜底」 ----------
IF (fDeltaPkpa <= 0.0) OR (fRefluxRatio < 0.0) THEN
    _bFault := TRUE;                             // 压降或回流比非法即锁存 / illegal drop or reflux latched
    uCause  := cDom;                             // 成因落码：组态越域 / cause domain violation
    _eState := eR97ClsFault;                     // 迁入故障相 / enter fault
ELSE
    CASE _eState OF
        eR97ClsIdle:
            _bArmTmr := FALSE;                   // 空闲不挂定时器 / timer disarmed
            IF bEnable THEN
                _eState := eR97ClsReflux;        // 使能进入全回流相 / enable enters total reflux
            END_IF
        eR97ClsReflux:
            _bArmTmr    := TRUE;                 // 武装全回流计时 / arm reflux timer
            _bTotReflux := TRUE;                 // 全回流指令 / total reflux command
            _bDraw      := FALSE;                // 禁止采出 / draw inhibited
            _fHeat      := cHeatStart;           // 建立期加热负荷 / heat during build-up
            IF tonReflux.Q THEN
                _eState := eR97ClsStab;          // 建立完成迁稳定相 / build-up done
            END_IF
        eR97ClsStab:
            _bTotReflux := TRUE;                 // 稳定期仍全回流 / still total reflux
            _bDraw      := FALSE;                // 禁止采出 / draw inhibited
            _fHeat      := cHeatStart;           // 保持加热负荷 / hold heat duty
            IF (ABS(fTrayTempC - fTempTargetC) <= cTolC) AND tonStable.Q THEN
                _eState := eR97ClsProd;          // 温度入容差且持续达标 / stable within tolerance
            END_IF
        eR97ClsProd:
            _bTotReflux := FALSE;                // 撤全回流 / total reflux released
            _bDraw      := TRUE;                 // 开始采出 / draw enabled
            _fHeat      := cHeatProd;            // 采出期加热负荷 / heat during draw
            IF tonDraw.Q THEN
                _eState := eR97ClsDone;          // 采出稳定迁完成相 / draw stable
            END_IF
        eR97ClsDone:
            _bArmTmr    := FALSE;                // 完成相停表 / timer stopped
            _bTotReflux := FALSE;                // 全回流指令复位 / reflux cleared
            _bDraw      := TRUE;                 // 保持采出 / keep drawing
            _fHeat      := cHeatProd;            // 保持采出加热 / hold draw heat
            IF NOT bEnable THEN
                _bDraw  := FALSE;                // 撤采出指令 / draw cleared
                _eState := eR97ClsIdle;          // 完成相退出边：撤使能回空闲，再使能必重走全回流与稳定相 / exit edge
            END_IF
        eR97ClsFault:
            _bArmTmr    := FALSE;                // 故障相停表 / timer stopped
            _bTotReflux := FALSE;                // 故障全停「安全侧」，与段7 出口同源 / safe side all-stop, same source as exit
            _bDraw      := FALSE;                // 故障禁采出 / draw inhibited on fault
            _fHeat      := 0.0;                  // 故障加热归零 / heat zeroed on fault
        ELSE
            _bFault := TRUE;                     // 非法相兜底 / illegal state fallback
            uCause  := cDom;                     // 成因落码：非法相／组态越域 / cause recorded
            _eState := eR97ClsFault;             // 迁入故障相 / enter fault
    END_CASE;
END_IF
    END_IF
END_IF

// ---------- 段6 中间量与出口并集复检「R19 三集合」 ----------
xMidFin := (_fHeat = _fHeat) AND ((_fHeat - _fHeat) = 0.0) AND (_fHeat <= cHeatMax);  // 中间量与出口并集
IF NOT xMidFin THEN
    _bFault := TRUE;                         // 中间量非有限亦锁存 / latch on non-finite intermediate
    _eState := eR97ClsFault;                     // 迁入故障相 / enter fault state
    uCause  := cNonFin;                      // 成因落码 / cause recorded
END_IF

// ---------- 段7 出口唯一最终裁决「R22 / R23」 ----------
IF _bFault OR (NOT bEnable) THEN
    xTotalReflux := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    xDrawProduct := FALSE;   // 故障侧布尔出口 / fault-side boolean output
    fHeatPct := 0.0;   // 故障侧实值出口 / fault-side real output
    xValid := FALSE;                         // 故障或未使能：输出安全侧 / fault or disabled: safe side
ELSE
    xValid := TRUE;                          // 正常：出口取内部结果 / normal: map internal results
xTotalReflux := _bTotReflux;                 // 全回流指令输出 / total reflux output
xDrawProduct := _bDraw;                      // 采出指令输出 / draw output
fHeatPct     := _fHeat;                      // 加热负荷输出 [%] / heat duty output
uCause       := cNone;                       // 无故障成因 / no fault cause
END_IF
END_FUNCTION_BLOCK
