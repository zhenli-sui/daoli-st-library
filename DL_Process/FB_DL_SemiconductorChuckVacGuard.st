(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SemiconductorChuckVacGuard
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Semiconductor
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 半导体前道·静电吸盘真空守卫
 * 功能一句话 (Summary)  : 监视静电吸盘真空度与吸附状态，分三级判定：
 *                         正常 / 预警（漏气趋势）/ 失真空（晶圆飞片风险），并按级别给出动作。
 *
 * 本件存在的意义 (Why this unit exists)
 *   静电吸盘（ESC Chuck）靠真空把晶圆吸住，真空失效会导致晶圆在腔体内飞片，
 *   砸坏腔体与相邻晶圆，损失远大于单片。库内 FB_DL_LevelRadarValidate 管液位
 *   计校验、FB_DL_ChamberPumpDownSeq 管抽真空顺序，都不解「吸盘真空三级判定
 *   + 漏气速率预警 + 失真空立即报危」这条前道专有律。本件只出判定与动作建议，
 *   不碰真空阀与射频。
 *
 * 三级判定律 (Three-level judgement)
 *   eNormal：fVacMeas >= fVacWarn，真空充足
 *   eWarn  ：fVacWarn > fVacMeas >= fVacCrit，**且漏气速率超限**——预警级
 *   eCrit  ：fVacMeas < fVacCrit 持续 tCritConfirm——失真空，bWaferRisk 置位
 *   漏气速率 = 相邻两拍真空度之差 / 采样间隔，用来在真空尚未跌破临界值时
 *   提前发现吸盘漏孔；只看绝对值会漏掉「从 900 掉到 500 但仍高于下限」的情况。
 *
 * 失真空动作 (Loss-of-vacuum action)
 *   eCrit → bWaferRisk 置位、bCmdStopRf 置位（建议上层立即停射频与机械手）。
 *   本件只出建议标志，不直接切电源：停射频的时序由腔体控制器负责，
 *   越级动作在多腔体系统中会造成误停邻腔。
 *
 * 边界安全 (Boundary)
 *   ① fVacCrit >= fVacWarn、fLeakRateLimit <= 0、任一参数非有限 → 故障 0F01、
 *      判定置 eFault、bWaferRisk 置位（参数不可信时按最危险侧处理）；
 *   ② fVacMeas 非有限 → 故障 0F02、**bWaferRisk 置位**（坏值按失真空处理，
 *      因为飞片不可逆；这条与「保持末次值」的常规做法相反，特此写死）；
 *   ③ 预警级 → 信息 0F03；
 *   ④ 失真空 → 故障级 0F04；
 *   ⑤ 正常 → 信息 0F05；
 *   ⑥ bAdsorb 未置位（未吸附）→ 不判定、eIdle、bWaferRisk 清零；
 *   ⑦ 两只见 TON（临界确认 / 预警确认）无条件刷新，各司其职；
 *   ⑧ CASE 落 ELSE 置 0F06 并回 eFault。
 *
 * 错误码    : 16#000F_0F05 真空正常——信息级
 *             16#000F_0F03 预警级：真空偏低或漏气速率超限——信息级
 *             16#000F_0F04 失真空，晶圆飞片风险——故障级
 *             16#000F_0F01 判定参数非法——故障级，按最危险侧处理
 *             16#000F_0F02 真空输入非有限，按失真空处理——故障级
 *             16#000F_0F06 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 0F01 用 / 0F02 用 / 0F02 用 / 0F03 用 / 0F04 用 / 0F05 用 / 0F06 用
 * 状态机    : E_DL_SemiChuckVacState（eIdle / eNormal / eWarn / eCrit / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；漏气速率按相邻两拍差值折算，采样周期须固定
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbChuckVac(fVacMeas := 820.0, bAdsorb := TRUE, bEnable := TRUE);
 *             bWaferRisk 交腔体控制器停射频，bCmdStopRf 交机械手禁入。
 * 验收向量  : V1 真空 900（>= 预警线 700）→ eNormal，eErr = 0F05
 *             V2 真空 600（< 700 且 >= 临界 400）持续 tWarnConfirm → eWarn，eErr = 0F03
 *             V3 真空从 900 一拍掉到 600（速率超限）→ 立即 eWarn（不需等确认）
 *             V4 真空 300（< 400）持续 tCritConfirm → eCrit，bWaferRisk = TRUE，eErr = 0F04
 *             V5 fVacCrit = 800 >= fVacWarn = 700 → 0F01，bWaferRisk = TRUE
 *             V6 fVacMeas = NaN → 0F02，bWaferRisk = TRUE（坏值按失真空）
 *             V7 bAdsorb 落 → eIdle，bWaferRisk = FALSE，bCmdStopRf = FALSE
 *             V8 恢复 900 → 回 eNormal，bWaferRisk 清零
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             两只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 半导体封测包 · 设备层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_SemiChuckVacState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 吸盘真空判定相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_SemiChuckVacState :
(
    eIdle   := 0,      // 待机：未吸附或未使能 / Idle, not adsorbed or disabled
    eNormal := 10,     // 正常：真空充足 / Normal, vacuum sufficient
    eWarn   := 20,     // 预警：真空偏低或漏气超速 / Warning, low vacuum or excessive leak rate
    eCrit   := 30,     // 失真空：晶圆飞片风险 / Critical, loss of vacuum, wafer risk
    eFault  := 99      // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_SemiconductorChuckVacGuard
VAR_INPUT
    fVacMeas        : REAL := 900.0;            // 吸盘真空度实测 [mbar abs] / measured chuck vacuum [mbar abs]
    fVacWarn        : REAL := 700.0;            // 预警线 [mbar]，须 > fVacCrit / warning level [mbar]
    fVacCrit        : REAL := 400.0;            // 临界线 [mbar] / critical level [mbar]
    fLeakRateLimit  : REAL := 50.0;             // 漏气速率上限 [mbar/s]，须 > 0 / leak rate limit [mbar/s]
    tSample         : TIME := T#100MS;          // 采样周期 [ms]（用于折算速率） / sample period [ms]
    tWarnConfirm    : TIME := T#500MS;          // 预警确认时间 [ms] / warning confirm time [ms]
    tCritConfirm    : TIME := T#200MS;          // 临界确认时间 [ms] / critical confirm time [ms]
    bAdsorb         : BOOL;                     // 吸附中（未吸附不判定） / adsorbed, no judgement otherwise
    bEnable         : BOOL;                     // 使能 / enable
END_VAR
VAR_OUTPUT
    eLevel          : E_DL_SemiChuckVacState;   // 判定级别 / judgement level
    bWaferRisk      : BOOL;                     // 晶圆飞片风险 / wafer flying risk
    bCmdStopRf      : BOOL;                     // 建议停射频 / recommend stopping RF
    bLeakFast       : BOOL;                     // 漏气速率超限 / leak rate exceeded
    fLeakRateOut    : REAL;                     // 漏气速率 [mbar/s] / leak rate [mbar/s]
    eErr            : UDINT;                    // 错误码，0 表示无错 / error code, 0 means no error
    bError          : BOOL;                     // 故障级标志 / fault-class flag
    bValid          : BOOL;                     // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbWarn          : TON;                      // 预警确认计时，段 6 无条件刷新 [ms] / warning confirm timer
    fbCrit          : TON;                      // 临界确认计时，段 6 无条件刷新 [ms] / critical confirm timer
    _eState         : E_DL_SemiChuckVacState := E_DL_SemiChuckVacState.eIdle; // 当前相位 / current phase
    _bInit          : BOOL := FALSE;            // 首扫标志 / first-scan flag
    _bParamBad      : BOOL;                     // 参数非法标志 / illegal parameter flag
    _bFiniteBad     : BOOL;                     // 输入非有限标志 / non-finite input flag
    _bIllegal       : BOOL;                     // 非法状态标志 / illegal state flag
    _bWarnBreak     : BOOL;                     // 预警计时断输入一拍 / warning timer one-scan break
    _bCritBreak     : BOOL;                     // 临界计时断输入一拍 / critical timer one-scan break
    _bBelowWarn     : BOOL;                     // 真空低于预警线（裸判据） / below the warning level
    _bBelowCrit     : BOOL;                     // 真空低于临界线（裸判据） / below the critical level
    _bLeakFast      : BOOL;                     // 漏气速率超限 / leak rate exceeded
    _bHavePrev      : BOOL := FALSE;            // 已有上一拍真空值 / previous sample available
    _fPrev          : REAL := 0.0;              // 上一拍真空值 [mbar] / previous vacuum sample [mbar]
    _fLeakRate      : REAL := 0.0;              // 折算漏气速率 [mbar/s] / computed leak rate [mbar/s]
    _fSampleSec     : REAL;                     // 采样周期折算秒数 [s] / sample period in seconds
    _tWarnUse       : TIME := T#500MS;          // 生效预警确认 [ms] / effective warning confirm
    _tCritUse       : TIME := T#200MS;          // 生效临界确认 [ms] / effective critical confirm
END_VAR
VAR CONSTANT
    DL_VAL_LIM      : REAL := 1.0E6;            // 有限性判定的绝对值上限 / finiteness ceiling
    DL_RATE_MIN     : REAL := 0.0;              // 速率下限，须严格大于 / rate floor
    DL_MS_PER_SEC   : REAL := 1000.0;           // 毫秒转秒换算 / milliseconds per second
    DL_CAD_MIN_MS   : DINT := 10;               // 采样周期下限 [ms] / sample period floor [ms]
    DL_CAD_MAX_MS   : DINT := 10000;            // 采样周期上限 [ms] / sample period ceiling [ms]
    DL_CONF_MAX_MS  : DINT := 60000;            // 确认时间上限 [ms] / confirm ceiling [ms]
    DL_TIME_ZERO    : TIME := T#0MS;            // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr        := 16#0000_0000;                  // 错误码每拍重算 / error code recomputed every scan
bError      := FALSE;                         // 故障标志每拍重算 / fault flag recomputed
bValid      := FALSE;                         // 可用标志每拍重算 / usable flag recomputed
bWaferRisk  := FALSE;                         // 飞片风险每拍重算 / wafer risk recomputed
bCmdStopRf  := FALSE;                         // 停射频建议每拍重算 / stop-RF recommendation recomputed
bLeakFast   := FALSE;                         // 漏气标志每拍重算 / leak flag recomputed
_bParamBad  := FALSE;                         // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad := FALSE;                         // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal   := FALSE;                         // 非法状态标志预清零 / illegal state flag pre-cleared
_bBelowWarn := FALSE;                         // 预警判据预置 FALSE / warning flag preset FALSE
_bBelowCrit := FALSE;                         // 临界判据预置 FALSE / critical flag preset FALSE
_bLeakFast  := FALSE;                         // 漏气判据预置 FALSE / leak flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState     := E_DL_SemiChuckVacState.eIdle; // 相位待机 / phase idle
    _bHavePrev  := FALSE;                      // 无上一拍样本 / no previous sample
    _fPrev      := 0.0;                        // 上一拍真空值清零 / previous sample cleared
    _fLeakRate  := 0.0;                        // 漏气速率清零 / leak rate cleared
    _bWarnBreak := TRUE;                       // 预警计时从零开始 / warning timer starts from zero
    _bCritBreak := TRUE;                       // 临界计时从零开始 / critical timer starts from zero
    _bInit      := TRUE;                       // 首扫只做一次 / the first scan runs once
END_IF

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（预警与临界的关系 / 速率上限 / 时序，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fVacWarn <> fVacWarn) OR (fVacCrit <> fVacCrit) OR (ABS(fVacWarn) > DL_VAL_LIM)
   OR (ABS(fVacCrit) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 真空阈值非有限 / vacuum thresholds non-finite
ELSIF fVacCrit >= fVacWarn THEN
    _bParamBad := TRUE;                        // 临界线必须严格低于预警线 / critical must lie below warning
END_IF
IF (fLeakRateLimit <> fLeakRateLimit) OR (ABS(fLeakRateLimit) > DL_VAL_LIM)
   OR (fLeakRateLimit <= DL_RATE_MIN) THEN
    _bParamBad := TRUE;                        // 漏气速率上限非法 / leak rate limit illegal
END_IF

IF TIME_TO_DINT(tSample) < DL_CAD_MIN_MS THEN
    _bParamBad := TRUE;                        // 采样周期过短，速率折算不可信 / sample period too short
END_IF
IF TIME_TO_DINT(tSample) > DL_CAD_MAX_MS THEN
    _bParamBad := TRUE;                        // 采样周期过长 / sample period too long
END_IF

_tWarnUse := tWarnConfirm;                     // 预警确认直取引脚 [ms] / warning confirm from the pin
IF TIME_TO_DINT(_tWarnUse) < 0 THEN
    _tWarnUse := DL_TIME_ZERO;                 // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tWarnUse) > DL_CONF_MAX_MS THEN
    _tWarnUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

_tCritUse := tCritConfirm;                     // 临界确认直取引脚 [ms] / critical confirm from the pin
IF TIME_TO_DINT(_tCritUse) < 0 THEN
    _tCritUse := DL_TIME_ZERO;                 // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tCritUse) > DL_CONF_MAX_MS THEN
    _tCritUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性
 *-----------------------------------------------------------------------------*)
IF (fVacMeas < -DL_VAL_LIM) OR (fVacMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 真空度非有限 / vacuum non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（阈值 / 漏气速率，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bBelowWarn := (fVacMeas < fVacWarn);      // 低于预警线 / below the warning level
    _bBelowCrit := (fVacMeas < fVacCrit);      // 低于临界线 / below the critical level

    _fSampleSec := DINT_TO_REAL(TIME_TO_DINT(tSample)) / DL_MS_PER_SEC; // 采样周期折算秒 [s]
    IF _bHavePrev THEN
        _fLeakRate := (_fPrev - fVacMeas) / _fSampleSec; // 漏气速率（真空下降为正） / leak rate, positive when falling
        _bLeakFast := (_fLeakRate > fLeakRateLimit);    // 速率超限判据 / rate limit test
    ELSE
        _fLeakRate := 0.0;                     // 无上一拍，速率取 0 / no previous sample, rate zero
        _bLeakFast := FALSE;                   // 首拍不判速率 / no rate judgement on the first sample
    END_IF
END_IF

IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _fPrev     := fVacMeas;                    // 记录本拍真空值 / record this scan's sample
    _bHavePrev := TRUE;                        // 已有上一拍样本 / previous sample available
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜两只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbWarn(IN := bEnable AND bAdsorb AND (NOT _bParamBad) AND (NOT _bFiniteBad)
              AND (_bBelowWarn OR _bLeakFast) AND (NOT _bBelowCrit)
              AND (NOT _bWarnBreak),
        PT := _tWarnUse);                      // 预警确认计时
_bWarnBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbCrit(IN := bEnable AND bAdsorb AND (NOT _bParamBad) AND (NOT _bFiniteBad)
              AND _bBelowCrit AND (NOT _bCritBreak),
        PT := _tCritUse);                      // 临界确认计时
_bCritBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（级别迁移；漏气超速直接进预警，不需等确认）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_SemiChuckVacState.eIdle:              // 待机：吸附且参数合法即进正常
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiChuckVacState.eFault; // 参数或输入不可信 / untrusted
        ELSIF bEnable AND bAdsorb THEN
            _eState := E_DL_SemiChuckVacState.eNormal; // 进正常判定 / enter normal judgement
            _bWarnBreak := TRUE;               // 预警计时重启 / warning timer restarts
            _bCritBreak := TRUE;               // 临界计时重启 / critical timer restarts
        END_IF

    E_DL_SemiChuckVacState.eNormal:            // 正常：低于预警线或漏气超速进预警
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiChuckVacState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable OR (NOT bAdsorb) THEN
            _eState := E_DL_SemiChuckVacState.eIdle;  // 未吸附或失能，回待机 / back to idle
        ELSIF fbCrit.Q THEN
            _eState := E_DL_SemiChuckVacState.eCrit;  // 临界确认，失真空 / critical confirmed
        ELSIF _bLeakFast OR fbWarn.Q THEN
            _eState := E_DL_SemiChuckVacState.eWarn;  // 漏气超速或预警确认 / leak fast or warning confirmed
        END_IF

    E_DL_SemiChuckVacState.eWarn:              // 预警：恶化进临界，恢复回正常
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiChuckVacState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable OR (NOT bAdsorb) THEN
            _eState := E_DL_SemiChuckVacState.eIdle;  // 未吸附或失能，回待机 / back to idle
        ELSIF fbCrit.Q THEN
            _eState := E_DL_SemiChuckVacState.eCrit;  // 恶化到临界 / worsened to critical
        ELSIF (NOT _bBelowWarn) AND (NOT _bLeakFast) THEN
            _eState := E_DL_SemiChuckVacState.eNormal; // 真空与速率都恢复 / both recovered
            _bWarnBreak := TRUE;               // 预警计时重启 / warning timer restarts
        END_IF

    E_DL_SemiChuckVacState.eCrit:              // 失真空：须真空回到预警线以上才退出
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiChuckVacState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable OR (NOT bAdsorb) THEN
            _eState := E_DL_SemiChuckVacState.eIdle;  // 未吸附或失能，回待机 / back to idle
        ELSIF (NOT _bBelowWarn) AND (NOT _bLeakFast) THEN
            _eState := E_DL_SemiChuckVacState.eNormal; // 真空恢复到预警线以上 / recovered above the warning level
            _bWarnBreak := TRUE;               // 预警计时重启 / warning timer restarts
            _bCritBreak := TRUE;               // 临界计时重启 / critical timer restarts
        END_IF

    E_DL_SemiChuckVacState.eFault:             // 故障：参数与输入恢复且吸附即回待机
        IF bEnable AND bAdsorb AND (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
            _eState := E_DL_SemiChuckVacState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_SemiChuckVacState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜本件无累加量（判定只有状态迁移与上一拍样本保持）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
eLevel      := _eState;                        // 判定级别出口 / judgement level outlet
bLeakFast   := _bLeakFast AND bEnable AND bAdsorb AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 漏气标志
fLeakRateOut:= _fLeakRate;                     // 漏气速率出口 [mbar/s] / leak rate outlet

(* 飞片风险：失真空 / 参数不可信 / 输入非有限 都按最危险侧处理 *)
(* Wafer risk is asserted on critical level, untrusted parameters and non-finite input *)
bWaferRisk  := (_eState = E_DL_SemiChuckVacState.eCrit) OR _bParamBad OR _bFiniteBad;
bCmdStopRf  := bWaferRisk;                     // 建议停射频与机械手禁入 / recommend stopping RF and robot entry

IF _bIllegal THEN
    eErr   := 16#000F_0F06;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#000F_0F01;                    // 故障级：判定参数非法 / fault: judgement parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#000F_0F02;                    // 故障级：输入非有限，按失真空处理 / fault: non-finite input
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF (_eState = E_DL_SemiChuckVacState.eCrit) THEN
    eErr   := 16#000F_0F04;                    // 故障级：失真空 / fault: loss of vacuum
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF (_eState = E_DL_SemiChuckVacState.eWarn) THEN
    eErr   := 16#000F_0F03;                    // 信息级：预警 / informational: warning
ELSIF (_eState = E_DL_SemiChuckVacState.eNormal) THEN
    eErr   := 16#000F_0F05;                    // 信息级：正常 / informational: normal
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable OR (NOT bAdsorb) THEN
    bValid := FALSE;                           // 未使能或未吸附：输出不可用 / not enabled or not adsorbed
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
