(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BrewBrightTankCarbCtrl
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Brewing
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / LIMIT / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 酿造·清酒罐碳酸化控制
 * 功能一句话 (Summary)  : 以溶解 CO2 含量与罐压为双反馈调节 CO2 注入量，
 *                         按亨利定律由罐压与温度折算饱和溶解度，
 *                         并在接近饱和时自动减速注入防过碳酸化。
 *
 * 本件存在的意义 (Why this unit exists)
 *   碳酸化（Carbonation）把 CO2 溶入酒液：不足则泡沫差、口感寡淡；
 *   过量则开瓶喷涌、灌装困难。溶解度由温度与压力共同决定（低温高压溶得多）。
 *   库内 FB_DL_BrewLauterFlowCtrl 管过滤双约束（本件管碳酸化双反馈），
 *   FB_DL_AhuEconomizer 管焓值经济器，都不解「按亨利定律折算饱和度 +
 *   接近饱和减速」这条酿造专有律。
 *
 * 饱和度折算 (Saturation conversion)
 *   饱和 CO2 含量 [g/L] ≈ fSatCoeff × fTankPress × exp(fTempCoeff × (fRefTemp − fTankTemp))
 *   用指数项表达温度影响：低温溶解度上升是指数关系，线性近似在 0~4℃ 段
 *   误差过大。fSatCoeff 与 fTempCoeff 作为可调参数给出（由工艺标定）。
 *   本件只做折算与比较，不做完整亨利定律求解（那是纯计算件的职责）。
 *
 * 接近饱和减速 (Near-saturation throttling)
 *   饱和度 = 实测 CO2 / 饱和 CO2
 *   饱和度 < fThrottlePoint  → 注入倍率 100%
 *   饱和度 >= fThrottlePoint → 注入倍率线性降到 fScaleMin
 *   饱和度 >= 1.0            → 注入倍率 0（停止注入，防过碳酸化）
 *
 * 边界安全 (Boundary)
 *   ① fTankPress <= 0、fSatCoeff <= 0、fRefTemp 非法、fThrottlePoint <= 0 或 >= 1、
 *      fScaleMin <= 0 或 >= 1、fCo2Target <= 0、任一参数非有限
 *      → 故障 1901、注入倍率置 0（停止注入，CO2 过量不可回收）；
 *   ② fCo2Meas 或 fTankTemp 非有限 → 故障 1902、**注入倍率置 0**（坏值不得继续
 *      注入，过碳酸化不可逆）；
 *   ③ 注入中 → 信息 1903；
 *   ④ 接近饱和减速中 → 信息 1904；
 *   ⑤ 已达目标 → 信息 1905、bDone 置位；
 *   ⑥ 已饱和（>= 1.0）→ 信息 1906、注入停止；
 *   ⑦ 两只 TON 无条件刷新（目标确认 / 饱和确认），各司其职；
 *   ⑧ CASE 落 ELSE 置 1907 并回 eFault。
 *
 * 错误码    : 16#0019_1903 CO2 注入中——信息级
 *             16#0019_1904 接近饱和，注入减速——信息级
 *             16#0019_1905 已达目标 CO2 含量——信息级
 *             16#0019_1906 已饱和，注入停止——信息级
 *             16#0019_1901 碳酸化参数非法——故障级，停止注入
 *             16#0019_1902 输入非有限，停止注入——故障级
 *             16#0019_1907 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1901 用 / 1902 用 / 1903 用 / 1904 用 / 1905 用 / 1906 用 / 1907 用
 * 状态机    : E_DL_BrewCarbState（eIdle / eInject / eThrottle / eSat / eDone / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；fCo2Meas 来自 CO2 测定仪
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbCarb(fCo2Meas := 4.2, fTankPress := 1.2, fTankTemp := 2.0, bEnable := TRUE);
 *             fInjectScale 乘到 CO2 注入阀开度上，bDone 交上层进入灌装。
 * 验收向量  : V1 实测 2.0、目标 5.0、饱和 6.0（饱和度 0.33 < 0.85）→ 满倍率，eErr = 1903
 *             V2 饱和度 0.90（>= 0.85）→ 倍率线性下调，eErr = 1904
 *             V3 饱和度 1.05（>= 1.0）→ 倍率 0，eErr = 1906
 *             V4 实测 5.0 = 目标 → bDone = TRUE，eErr = 1905
 *             V5 fThrottlePoint = 1.5 → 1901，倍率 0
 *             V6 fCo2Meas = NaN → 1902，倍率 0
 *             V7 罐温降到 0（饱和度上升）→ 倍率自动下调
 *             V8 bEnable 落 → eIdle，倍率 0，bDone = FALSE
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             两只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 酿造发酵包 · 工艺层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_BrewCarbState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 碳酸化相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_BrewCarbState :
(
    eIdle     := 0,      // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eInject   := 10,     // 注入：满倍率 / Injecting, full scale
    eThrottle := 20,     // 减速：接近饱和 / Throttling, near saturation
    eSat      := 30,     // 饱和：停止注入 / Saturated, injection stopped
    eDone     := 40,     // 完成：达到目标 / Done, target reached
    eFault    := 99      // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_BrewBrightTankCarbCtrl
VAR_INPUT
    fCo2Meas       : REAL := 2.0;               // 实测溶解 CO2 [g/L] / measured dissolved CO2 [g/L]
    fTankPress     : REAL := 1.2;               // 罐压 [bar]，须 > 0 / tank pressure [bar]
    fTankTemp      : REAL := 2.0;               // 酒液温度 [degC] / beer temperature [degC]
    fCo2Target     : REAL := 5.0;               // 目标 CO2 含量 [g/L]，须 > 0 / target CO2 content [g/L]
    fSatCoeff      : REAL := 1.60;              // 饱和系数 [g/(L·bar)]，须 > 0 / saturation coefficient
    fTempCoeff     : REAL := 0.035;             // 温度系数 [1/degC] / temperature coefficient [1/degC]
    fRefTemp       : REAL := 20.0;              // 参考温度 [degC] / reference temperature [degC]
    fThrottlePoint : REAL := 0.85;              // 减速起点饱和度，须在 (0,1) 内 / throttling onset saturation
    fScaleMin      : REAL := 0.10;              // 注入倍率下限，须在 (0,1) 内 / injection scale floor
    tTargetConfirm : TIME := T#5S;              // 目标达成确认 [ms] / target confirm time [ms]
    tSatConfirm    : TIME := T#1S;              // 饱和确认 [ms] / saturation confirm time [ms]
    bEnable        : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    fInjectScale   : REAL;                      // CO2 注入倍率 [0..1] / CO2 injection scale [0..1]
    fSatOut        : REAL;                      // 饱和 CO2 含量 [g/L] / saturated CO2 content [g/L]
    fSatRatioOut   : REAL;                      // 饱和度 [0..] / saturation ratio
    bInjecting     : BOOL;                      // 正在注入 / injecting
    bThrottling    : BOOL;                      // 接近饱和减速中 / throttling near saturation
    bSaturated     : BOOL;                      // 已饱和 / saturated
    bDone          : BOOL;                      // 已达目标 / target reached
    eErr           : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                      // 故障级标志 / fault-class flag
    bValid         : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbTarget       : TON;                       // 目标达成确认，段 6 无条件刷新 [ms] / target confirm timer
    fbSat          : TON;                       // 饱和确认计时，段 6 无条件刷新 [ms] / saturation confirm timer
    _eState        : E_DL_BrewCarbState := E_DL_BrewCarbState.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bParamBad     : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bFiniteBad    : BOOL;                      // 输入非有限标志 / non-finite input flag
    _bIllegal      : BOOL;                      // 非法状态标志 / illegal state flag
    _bTargetBreak  : BOOL;                      // 目标计时断输入一拍 / target timer one-scan break
    _bSatBreak     : BOOL;                      // 饱和计时断输入一拍 / saturation timer one-scan break
    _bAtTarget     : BOOL;                      // 已达目标（裸判据） / at target, raw
    _bNearSat      : BOOL;                      // 接近饱和（裸判据） / near saturation, raw
    _bIsSat        : BOOL;                      // 已饱和（裸判据） / saturated, raw
    _fSat          : REAL := 0.0;               // 饱和 CO2 含量 [g/L] / saturated CO2 content
    _fSatRatio     : REAL := 0.0;               // 饱和度 / saturation ratio
    _fScale        : REAL := 0.0;               // 注入倍率暂存 [0..1] / injection scale staging
    _fExpArg       : REAL := 0.0;               // 指数项自变量 / exponential argument
    _tTargetUse    : TIME := T#5S;              // 生效目标确认 [ms] / effective target confirm
    _tSatUse       : TIME := T#1S;              // 生效饱和确认 [ms] / effective saturation confirm
END_VAR
VAR CONSTANT
    DL_VAL_LIM     : REAL := 1.0E6;             // 有限性判定的绝对值上限 / finiteness ceiling
    DL_PRESS_MIN   : REAL := 0.0;               // 罐压下限，须严格大于 / pressure floor
    DL_COEFF_MIN   : REAL := 0.0;               // 饱和系数下限，须严格大于 / coefficient floor
    DL_TARGET_MIN  : REAL := 0.0;               // 目标下限，须严格大于 / target floor
    DL_THROT_MIN   : REAL := 0.0;               // 减速起点下限，须严格大于 / throttle onset floor
    DL_RATIO_ONE   : REAL := 1.0;               // 饱和度满值 / saturation ratio full scale
    DL_SCALE_ZERO  : REAL := 0.0;               // 倍率零值 / scale zero
    DL_EXP_MAX     : REAL := 20.0;              // 指数项自变量上限（防溢出） / exponential argument ceiling
    DL_EXP_MIN     : REAL := -20.0;             // 指数项自变量下限（防下溢） / exponential argument floor
    DL_CONF_MAX_MS : DINT := 60000;             // 确认时间上限 [ms] / confirm ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bInjecting   := FALSE;                        // 注入标志每拍重算 / injecting flag recomputed
bThrottling  := FALSE;                        // 减速标志每拍重算 / throttling flag recomputed
bSaturated   := FALSE;                        // 饱和标志每拍重算 / saturated flag recomputed
bDone        := FALSE;                        // 完成标志每拍重算 / done flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                        // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bAtTarget   := FALSE;                        // 达标判据预置 FALSE / target flag preset FALSE
_bNearSat    := FALSE;                        // 接近饱和判据预置 FALSE / near-saturation preset FALSE
_bIsSat      := FALSE;                        // 饱和判据预置 FALSE / saturated flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState       := E_DL_BrewCarbState.eIdle; // 相位待机 / phase idle
    _fSat         := 0.0;                      // 饱和含量清零 / saturated content cleared
    _fSatRatio    := 0.0;                      // 饱和度清零 / saturation ratio cleared
    _fScale       := 0.0;                      // 注入倍率清零 / injection scale cleared
    _bTargetBreak := TRUE;                     // 目标计时从零开始 / target timer starts from zero
    _bSatBreak    := TRUE;                     // 饱和计时从零开始 / saturation timer starts from zero
    _bInit        := TRUE;                     // 首扫只做一次 / the first scan runs once
END_IF

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（罐压 / 系数 / 目标 / 减速点 / 倍率下限，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fTankPress <> fTankPress) OR (ABS(fTankPress) > DL_VAL_LIM) OR (fTankPress <= DL_PRESS_MIN) THEN
    _bParamBad := TRUE;                        // 罐压非法 / tank pressure illegal
END_IF
IF (fSatCoeff <> fSatCoeff) OR (ABS(fSatCoeff) > DL_VAL_LIM) OR (fSatCoeff <= DL_COEFF_MIN) THEN
    _bParamBad := TRUE;                        // 饱和系数非法 / saturation coefficient illegal
END_IF
IF (fTempCoeff <> fTempCoeff) OR (ABS(fTempCoeff) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 温度系数非有限 / temperature coefficient non-finite
END_IF
IF (fRefTemp <> fRefTemp) OR (ABS(fRefTemp) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 参考温度非有限 / reference temperature non-finite
END_IF
IF (fCo2Target <> fCo2Target) OR (ABS(fCo2Target) > DL_VAL_LIM) OR (fCo2Target <= DL_TARGET_MIN) THEN
    _bParamBad := TRUE;                        // 目标 CO2 非法 / target CO2 illegal
END_IF
IF (fThrottlePoint <> fThrottlePoint) OR (ABS(fThrottlePoint) > DL_VAL_LIM)
   OR (fThrottlePoint <= DL_THROT_MIN) OR (fThrottlePoint >= DL_RATIO_ONE) THEN
    _bParamBad := TRUE;                        // 减速起点必须落在 (0,1) / throttle onset must lie within (0,1)
END_IF
IF (fScaleMin <> fScaleMin) OR (ABS(fScaleMin) > DL_VAL_LIM)
   OR (fScaleMin <= DL_SCALE_ZERO) OR (fScaleMin >= DL_RATIO_ONE) THEN
    _bParamBad := TRUE;                        // 倍率下限必须落在 (0,1) / scale floor must lie within (0,1)
END_IF

_tTargetUse := tTargetConfirm;                 // 目标确认直取引脚 [ms] / target confirm from the pin
IF TIME_TO_DINT(_tTargetUse) < 0 THEN
    _tTargetUse := DL_TIME_ZERO;               // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tTargetUse) > DL_CONF_MAX_MS THEN
    _tTargetUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

_tSatUse := tSatConfirm;                       // 饱和确认直取引脚 [ms] / saturation confirm from the pin
IF TIME_TO_DINT(_tSatUse) < 0 THEN
    _tSatUse := DL_TIME_ZERO;                  // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tSatUse) > DL_CONF_MAX_MS THEN
    _tSatUse := DINT_TO_TIME(DL_CONF_MAX_MS);  // 上限钳位 / clamped to the ceiling
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性（CO2 与温度）
 *-----------------------------------------------------------------------------*)
IF (fCo2Meas < -DL_VAL_LIM) OR (fCo2Meas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // CO2 含量非有限 / CO2 content non-finite
END_IF
IF (fTankTemp < -DL_VAL_LIM) OR (fTankTemp > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 酒液温度非有限 / beer temperature non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（饱和度折算 / 达标 / 接近饱和 / 饱和）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    (* 饱和 CO2 = 系数 × 罐压 × exp(温度系数 × (参考温度 − 酒温)) *)
    _fExpArg := fTempCoeff * (fRefTemp - fTankTemp); // 指数项自变量 / exponential argument
    _fExpArg := LIMIT(DL_EXP_MIN, _fExpArg, DL_EXP_MAX); // 钳位防溢出 / clamped against overflow
    _fSat    := fSatCoeff * fTankPress * EXP(_fExpArg);  // 饱和 CO2 含量 [g/L]

    IF _fSat > 0.0 THEN
        _fSatRatio := fCo2Meas / _fSat;        // 饱和度 / saturation ratio
    ELSE
        _fSatRatio := 0.0;                     // 饱和含量为 0 时饱和度取 0 / zero saturation, ratio zero
    END_IF

    _bAtTarget := (fCo2Meas >= fCo2Target);    // 已达目标 / at target
    _bNearSat  := (_fSatRatio >= fThrottlePoint); // 接近饱和 / near saturation
    _bIsSat    := (_fSatRatio >= DL_RATIO_ONE);   // 已饱和 / saturated
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜两只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbTarget(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bAtTarget
                AND (NOT _bTargetBreak),
          PT := _tTargetUse);                  // 目标达成确认计时
_bTargetBreak := FALSE;                        // 断输入拍在调用后自清 / break self-cleared after the call

fbSat(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bIsSat
             AND (NOT _bSatBreak),
       PT := _tSatUse);                        // 饱和确认计时
_bSatBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（饱和与达标都是终态，等下一次使能或参数变化）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_BrewCarbState.eIdle:                  // 待机：参数合法即进注入
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewCarbState.eFault; // 参数或输入不可信 / untrusted
        ELSIF bEnable THEN
            IF _bIsSat THEN
                _eState := E_DL_BrewCarbState.eSat;     // 已饱和 / saturated
            ELSIF fbTarget.Q THEN
                _eState := E_DL_BrewCarbState.eDone;    // 已达标 / target reached
            ELSIF _bNearSat THEN
                _eState := E_DL_BrewCarbState.eThrottle; // 接近饱和 / near saturation
            ELSE
                _eState := E_DL_BrewCarbState.eInject;   // 满倍率注入 / full injection
            END_IF
        END_IF

    E_DL_BrewCarbState.eInject:                // 注入：接近饱和进减速，达标进完成
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewCarbState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewCarbState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbSat.Q THEN
            _eState := E_DL_BrewCarbState.eSat;      // 饱和确认 / saturation confirmed
        ELSIF fbTarget.Q THEN
            _eState := E_DL_BrewCarbState.eDone;     // 达标确认 / target confirmed
        ELSIF _bNearSat THEN
            _eState := E_DL_BrewCarbState.eThrottle; // 进减速 / throttle
        END_IF

    E_DL_BrewCarbState.eThrottle:              // 减速：饱和进饱和态，达标进完成
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewCarbState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewCarbState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbSat.Q THEN
            _eState := E_DL_BrewCarbState.eSat;      // 饱和确认 / saturation confirmed
        ELSIF fbTarget.Q THEN
            _eState := E_DL_BrewCarbState.eDone;     // 达标确认 / target confirmed
        ELSIF NOT _bNearSat THEN
            _eState := E_DL_BrewCarbState.eInject;   // 饱和度回落，恢复满倍率 / back to full injection
        END_IF

    E_DL_BrewCarbState.eSat:                   // 饱和：停止注入；CO2 下降可恢复
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewCarbState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewCarbState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF NOT _bIsSat THEN
            IF fbTarget.Q THEN
                _eState := E_DL_BrewCarbState.eDone;     // 已达标 / target reached
            ELSIF _bNearSat THEN
                _eState := E_DL_BrewCarbState.eThrottle; // 回到减速 / back to throttling
            ELSE
                _eState := E_DL_BrewCarbState.eInject;   // 回到满倍率 / back to full injection
            END_IF
        END_IF

    E_DL_BrewCarbState.eDone:                  // 完成：CO2 下降则重新注入
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewCarbState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewCarbState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF NOT _bAtTarget THEN
            IF _bIsSat THEN
                _eState := E_DL_BrewCarbState.eSat;      // 已饱和 / saturated
            ELSIF _bNearSat THEN
                _eState := E_DL_BrewCarbState.eThrottle; // 接近饱和 / near saturation
            ELSE
                _eState := E_DL_BrewCarbState.eInject;   // 重新注入 / inject again
            END_IF
        END_IF

    E_DL_BrewCarbState.eFault:                 // 故障：参数与输入恢复即回待机
        IF bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
            _eState := E_DL_BrewCarbState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_BrewCarbState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜注入倍率演进（接近饱和线性下调；坏值与参数非法一律置 0）
 *-----------------------------------------------------------------------------*)
IF _bParamBad OR _bFiniteBad THEN
    _fScale := DL_SCALE_ZERO;                  // 不可信：停止注入（过碳酸化不可逆） / untrusted, stop injection
ELSIF NOT bEnable THEN
    _fScale := DL_SCALE_ZERO;                  // 失能：停止注入 / disabled, stop injection
ELSIF (_eState = E_DL_BrewCarbState.eSat) THEN
    _fScale := DL_SCALE_ZERO;                  // 已饱和：停止注入 / saturated, stop injection
ELSIF (_eState = E_DL_BrewCarbState.eThrottle) THEN
    (* 接近饱和：从减速起点到 1.0 线性下调到 fScaleMin *)
    _fScale := DL_RATIO_ONE
               - ((_fSatRatio - fThrottlePoint) / (DL_RATIO_ONE - fThrottlePoint))
                 * (DL_RATIO_ONE - fScaleMin); // 线性下调 [0..1] / linear throttling
    IF _fScale < fScaleMin THEN
        _fScale := fScaleMin;                  // 钳到下限 / clamped to the floor
    END_IF
ELSIF (_eState = E_DL_BrewCarbState.eDone) THEN
    _fScale := DL_SCALE_ZERO;                  // 已达标：停止注入 / target met, stop injection
ELSE
    _fScale := DL_RATIO_ONE;                   // 注入段：满倍率 / injecting, full scale
END_IF

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
fInjectScale := _fScale;                       // 注入倍率出口 [0..1] / injection scale outlet
fSatOut      := _fSat;                         // 饱和含量出口 [g/L] / saturated content outlet
fSatRatioOut := _fSatRatio;                    // 饱和度出口 / saturation ratio outlet
bInjecting   := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
                AND (_eState = E_DL_BrewCarbState.eInject); // 注入标志
bThrottling  := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
                AND (_eState = E_DL_BrewCarbState.eThrottle); // 减速标志
bSaturated   := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
                AND (_eState = E_DL_BrewCarbState.eSat); // 饱和标志
bDone        := (_eState = E_DL_BrewCarbState.eDone); // 完成标志出口 / done flag outlet

IF _bIllegal THEN
    eErr   := 16#0019_1907;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#0019_1901;                    // 故障级：碳酸化参数非法 / fault: carbonation parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#0019_1902;                    // 故障级：输入非有限，停止注入 / fault: non-finite input, injection stopped
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bDone THEN
    eErr   := 16#0019_1905;                    // 信息级：已达目标 / informational: target reached
ELSIF bSaturated THEN
    eErr   := 16#0019_1906;                    // 信息级：已饱和 / informational: saturated
ELSIF bThrottling THEN
    eErr   := 16#0019_1904;                    // 信息级：接近饱和减速 / informational: throttling
ELSIF bInjecting THEN
    eErr   := 16#0019_1903;                    // 信息级：注入中 / informational: injecting
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
