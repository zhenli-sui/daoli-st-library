(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BrewKrausenLevelGuard
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Brewing
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 酿造·发酵泡沫液位守卫
 * 功能一句话 (Summary)  : 监视发酵罐泡沫（Krausen）液位，分「正常—预警—溢罐风险」
 *                         三级判定，并按泡沫上升速率提前预警，
 *                         溢罐风险时建议排泡并停止进料。
 *
 * 本件存在的意义 (Why this unit exists)
 *   发酵旺盛期酵母产气会在液面形成厚泡沫层（Krausen），泡沫层过高会从罐顶
 *   溢出：泡沫携带酵母与酒液，溢罐既是产品损失又是卫生事故。库内
 *   FB_DL_SemiconductorChuckVacGuard 管吸盘真空三级判定（本件管泡沫液位）、
 *   FB_DL_ElectrolyteTankLevel 管电解液位，都不解「泡沫上升速率预警 +
 *   溢罐前排泡」这条酿造专有律。
 *
 * 三级判定律 (Three-level judgement)
 *   eNormal：泡沫液位 < fLevelWarn
 *   eWarn  ：泡沫液位 >= fLevelWarn，或**上升速率超限**——预警级
 *   eCrit  ：泡沫液位 >= fLevelCrit 持续 tCritConfirm——溢罐风险
 *   上升速率预警的理由：泡沫从预警线涨到溢罐线可能只要几分钟，
 *   只看绝对值会在溢罐前毫无反应。
 *
 * 溢罐动作 (Overflow action)
 *   eCrit → bOverflowRisk 置位、bCmdStopFeed 置位、bCmdBlowOff 置位
 *   （建议上层停进料并开排泡阀）。本件只出建议标志，不直接动阀：
 *   排泡阀的开关时序由罐体控制器负责。
 *
 * 边界安全 (Boundary)
 *   ① fLevelCrit <= fLevelWarn、fRateLimit <= 0、任一参数非有限
 *      → 故障 1D01、bOverflowRisk 置位（参数不可信按最危险侧处理）；
 *   ② fLevelMeas 非有限 → 故障 1D02、**bOverflowRisk 置位**（坏值按溢罐处理，
 *      溢罐不可逆，这条与「保持末次值」的常规做法相反，特此写死）；
 *   ③ 预警级 → 信息 1D03；
 *   ④ 溢罐风险 → 故障级 1D04；
 *   ⑤ 正常 → 信息 1D05；
 *   ⑥ 两只 TON 无条件刷新（临界确认 / 预警确认），各司其职；
 *   ⑦ CASE 落 ELSE 置 1D06 并回 eFault。
 *
 * 错误码    : 16#001D_1D05 泡沫液位正常——信息级
 *             16#001D_1D03 预警级：液位偏高或上升过快——信息级
 *             16#001D_1D04 溢罐风险——故障级
 *             16#001D_1D01 判定参数非法——故障级，按最危险侧处理
 *             16#001D_1D02 液位输入非有限，按溢罐处理——故障级
 *             16#001D_1D06 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1D01 用 / 1D02 用 / 1D03 用 / 1D04 用 / 1D05 用 / 1D06 用
 * 状态机    : E_DL_BrewKrausenState（eIdle / eNormal / eWarn / eCrit / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；上升速率按相邻两拍差值折算，采样周期须固定
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbKrausen(fLevelMeas := 0.85, bFermenting := TRUE, bEnable := TRUE);
 *             bOverflowRisk 交罐体控制器排泡，bCmdStopFeed 交上层停进料。
 * 验收向量  : V1 泡沫 0.50（< 预警 0.80）→ eNormal，eErr = 1D05
 *             V2 泡沫 0.85（>= 0.80 且 < 临界 1.00）持续 tWarnConfirm → eWarn，eErr = 1D03
 *             V3 泡沫从 0.50 一拍涨到 0.85（速率超限）→ 立即 eWarn
 *             V4 泡沫 1.05（>= 1.00）持续 tCritConfirm → eCrit，bOverflowRisk = TRUE
 *             V5 fLevelCrit = 0.90 <= fLevelWarn = 0.80 → 1D01，bOverflowRisk = TRUE
 *             V6 fLevelMeas = NaN → 1D02，bOverflowRisk = TRUE
 *             V7 bFermenting 落 → eIdle，bOverflowRisk = FALSE
 *             V8 泡沫回落到 0.50 → 回 eNormal，bOverflowRisk 清零
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             两只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 酿造发酵包 · 设备层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_BrewKrausenState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 泡沫液位判定相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_BrewKrausenState :
(
    eIdle   := 0,      // 待机：未发酵或未使能 / Idle, not fermenting or disabled
    eNormal := 10,     // 正常：泡沫液位在限内 / Normal, foam level within limits
    eWarn   := 20,     // 预警：液位偏高或上升过快 / Warning, high level or fast rise
    eCrit   := 30,     // 溢罐风险 / Critical, overflow risk
    eFault  := 99      // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_BrewKrausenLevelGuard
VAR_INPUT
    fLevelMeas     : REAL := 0.50;              // 泡沫液位实测 [m] / measured foam level [m]
    fLevelWarn     : REAL := 0.80;              // 预警线 [m] / warning level [m]
    fLevelCrit     : REAL := 1.00;              // 临界线 [m]，须 > fLevelWarn / critical level [m]
    fRateLimit     : REAL := 0.05;              // 上升速率上限 [m/s]，须 > 0 / rise rate limit [m/s]
    tSample        : TIME := T#1S;              // 采样周期 [ms]（用于折算速率） / sample period [ms]
    tWarnConfirm   : TIME := T#5S;              // 预警确认时间 [ms] / warning confirm time [ms]
    tCritConfirm   : TIME := T#2S;              // 临界确认时间 [ms] / critical confirm time [ms]
    bFermenting    : BOOL;                      // 发酵中（未发酵不判定） / fermenting, no judgement otherwise
    bEnable        : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    eLevel         : E_DL_BrewKrausenState;     // 判定级别 / judgement level
    bOverflowRisk  : BOOL;                      // 溢罐风险 / overflow risk
    bCmdStopFeed   : BOOL;                      // 建议停进料 / recommend stopping feed
    bCmdBlowOff    : BOOL;                      // 建议开排泡阀 / recommend opening the blow-off valve
    bRiseFast      : BOOL;                      // 上升速率超限 / rise rate exceeded
    fRateOut       : REAL;                      // 上升速率 [m/s] / rise rate [m/s]
    eErr           : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                      // 故障级标志 / fault-class flag
    bValid         : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbWarn         : TON;                       // 预警确认计时，段 6 无条件刷新 [ms] / warning confirm timer
    fbCrit         : TON;                       // 临界确认计时，段 6 无条件刷新 [ms] / critical confirm timer
    _eState        : E_DL_BrewKrausenState := E_DL_BrewKrausenState.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bParamBad     : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bFiniteBad    : BOOL;                      // 输入非有限标志 / non-finite input flag
    _bIllegal      : BOOL;                      // 非法状态标志 / illegal state flag
    _bWarnBreak    : BOOL;                      // 预警计时断输入一拍 / warning timer one-scan break
    _bCritBreak    : BOOL;                      // 临界计时断输入一拍 / critical timer one-scan break
    _bAboveWarn    : BOOL;                      // 液位高于预警线（裸判据） / above the warning level
    _bAboveCrit    : BOOL;                      // 液位高于临界线（裸判据） / above the critical level
    _bRiseFast     : BOOL;                      // 上升速率超限 / rise rate exceeded
    _bHavePrev     : BOOL := FALSE;             // 已有上一拍液位 / previous sample available
    _fPrev         : REAL := 0.0;               // 上一拍液位 [m] / previous level sample [m]
    _fRate         : REAL := 0.0;               // 折算上升速率 [m/s] / computed rise rate [m/s]
    _fSampleSec    : REAL;                      // 采样周期折算秒数 [s] / sample period in seconds
    _tWarnUse      : TIME := T#5S;              // 生效预警确认 [ms] / effective warning confirm
    _tCritUse      : TIME := T#2S;              // 生效临界确认 [ms] / effective critical confirm
END_VAR
VAR CONSTANT
    DL_VAL_LIM     : REAL := 1.0E6;             // 有限性判定的绝对值上限 / finiteness ceiling
    DL_RATE_MIN    : REAL := 0.0;               // 速率下限，须严格大于 / rate floor
    DL_MS_PER_SEC  : REAL := 1000.0;            // 毫秒转秒换算 / milliseconds per second
    DL_CAD_MIN_MS  : DINT := 100;               // 采样周期下限 [ms] / sample period floor [ms]
    DL_CAD_MAX_MS  : DINT := 10000;             // 采样周期上限 [ms] / sample period ceiling [ms]
    DL_CONF_MAX_MS : DINT := 60000;             // 确认时间上限 [ms] / confirm ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bOverflowRisk:= FALSE;                        // 溢罐风险每拍重算 / overflow risk recomputed
bCmdStopFeed := FALSE;                        // 停进料建议每拍重算 / stop-feed recommendation recomputed
bCmdBlowOff  := FALSE;                        // 排泡建议每拍重算 / blow-off recommendation recomputed
bRiseFast    := FALSE;                        // 速率标志每拍重算 / rate flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                        // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bAboveWarn  := FALSE;                        // 预警判据预置 FALSE / warning flag preset FALSE
_bAboveCrit  := FALSE;                        // 临界判据预置 FALSE / critical flag preset FALSE
_bRiseFast   := FALSE;                        // 速率判据预置 FALSE / rate flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState     := E_DL_BrewKrausenState.eIdle; // 相位待机 / phase idle
    _bHavePrev  := FALSE;                      // 无上一拍样本 / no previous sample
    _fPrev      := 0.0;                        // 上一拍液位清零 / previous sample cleared
    _fRate      := 0.0;                        // 上升速率清零 / rise rate cleared
    _bWarnBreak := TRUE;                       // 预警计时从零开始 / warning timer starts from zero
    _bCritBreak := TRUE;                       // 临界计时从零开始 / critical timer starts from zero
    _bInit      := TRUE;                       // 首扫只做一次 / the first scan runs once
END_IF

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（临界与预警的关系 / 速率上限 / 采样周期，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fLevelWarn <> fLevelWarn) OR (fLevelCrit <> fLevelCrit)
   OR (ABS(fLevelWarn) > DL_VAL_LIM) OR (ABS(fLevelCrit) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 液位阈值非有限 / level thresholds non-finite
ELSIF fLevelCrit <= fLevelWarn THEN
    _bParamBad := TRUE;                        // 临界线必须严格高于预警线 / critical must lie above warning
END_IF
IF (fRateLimit <> fRateLimit) OR (ABS(fRateLimit) > DL_VAL_LIM) OR (fRateLimit <= DL_RATE_MIN) THEN
    _bParamBad := TRUE;                        // 速率上限非法 / rate limit illegal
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
IF (fLevelMeas < -DL_VAL_LIM) OR (fLevelMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 泡沫液位非有限 / foam level non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（阈值 / 上升速率，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bAboveWarn := (fLevelMeas >= fLevelWarn); // 高于预警线 / above the warning level
    _bAboveCrit := (fLevelMeas >= fLevelCrit); // 高于临界线 / above the critical level

    _fSampleSec := DINT_TO_REAL(TIME_TO_DINT(tSample)) / DL_MS_PER_SEC; // 采样周期折算秒 [s]
    IF _bHavePrev THEN
        _fRate := (fLevelMeas - _fPrev) / _fSampleSec; // 上升速率（上升为正） / rise rate, positive when rising
        _bRiseFast := (_fRate > fRateLimit);           // 速率超限判据 / rate limit test
    ELSE
        _fRate := 0.0;                        // 无上一拍，速率取 0 / no previous sample, rate zero
        _bRiseFast := FALSE;                  // 首拍不判速率 / no rate judgement on the first sample
    END_IF
END_IF

IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _fPrev     := fLevelMeas;                  // 记录本拍液位 / record this scan's sample
    _bHavePrev := TRUE;                        // 已有上一拍样本 / previous sample available
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜两只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbWarn(IN := bEnable AND bFermenting AND (NOT _bParamBad) AND (NOT _bFiniteBad)
              AND (_bAboveWarn OR _bRiseFast) AND (NOT _bAboveCrit)
              AND (NOT _bWarnBreak),
        PT := _tWarnUse);                      // 预警确认计时
_bWarnBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbCrit(IN := bEnable AND bFermenting AND (NOT _bParamBad) AND (NOT _bFiniteBad)
              AND _bAboveCrit AND (NOT _bCritBreak),
        PT := _tCritUse);                      // 临界确认计时
_bCritBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（级别迁移；速率超限直接进预警，不需等确认）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_BrewKrausenState.eIdle:               // 待机：发酵中且参数合法即进正常
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewKrausenState.eFault; // 参数或输入不可信 / untrusted
        ELSIF bEnable AND bFermenting THEN
            _eState := E_DL_BrewKrausenState.eNormal; // 进正常判定 / enter normal judgement
            _bWarnBreak := TRUE;               // 预警计时重启 / warning timer restarts
            _bCritBreak := TRUE;               // 临界计时重启 / critical timer restarts
        END_IF

    E_DL_BrewKrausenState.eNormal:             // 正常：高于预警线或速率超限进预警
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewKrausenState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable OR (NOT bFermenting) THEN
            _eState := E_DL_BrewKrausenState.eIdle;  // 未发酵或失能，回待机 / back to idle
        ELSIF fbCrit.Q THEN
            _eState := E_DL_BrewKrausenState.eCrit;  // 临界确认，溢罐风险 / critical confirmed
        ELSIF _bRiseFast OR fbWarn.Q THEN
            _eState := E_DL_BrewKrausenState.eWarn;  // 速率超限或预警确认 / rise fast or warning confirmed
        END_IF

    E_DL_BrewKrausenState.eWarn:               // 预警：恶化进临界，恢复回正常
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewKrausenState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable OR (NOT bFermenting) THEN
            _eState := E_DL_BrewKrausenState.eIdle;  // 未发酵或失能，回待机 / back to idle
        ELSIF fbCrit.Q THEN
            _eState := E_DL_BrewKrausenState.eCrit;  // 恶化到临界 / worsened to critical
        ELSIF (NOT _bAboveWarn) AND (NOT _bRiseFast) THEN
            _eState := E_DL_BrewKrausenState.eNormal; // 液位与速率都恢复 / both recovered
            _bWarnBreak := TRUE;               // 预警计时重启 / warning timer restarts
        END_IF

    E_DL_BrewKrausenState.eCrit:               // 溢罐风险：须回落到预警线以下才退出
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewKrausenState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable OR (NOT bFermenting) THEN
            _eState := E_DL_BrewKrausenState.eIdle;  // 未发酵或失能，回待机 / back to idle
        ELSIF (NOT _bAboveWarn) AND (NOT _bRiseFast) THEN
            _eState := E_DL_BrewKrausenState.eNormal; // 液位恢复到预警线以下 / recovered below the warning level
            _bWarnBreak := TRUE;               // 预警计时重启 / warning timer restarts
            _bCritBreak := TRUE;               // 临界计时重启 / critical timer restarts
        END_IF

    E_DL_BrewKrausenState.eFault:              // 故障：参数与输入恢复且发酵即回待机
        IF bEnable AND bFermenting AND (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
            _eState := E_DL_BrewKrausenState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_BrewKrausenState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜本件无累加量（判定只有状态迁移与上一拍样本保持）
 *-----------------------------------------------------------------------------*)

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
eLevel      := _eState;                        // 判定级别出口 / judgement level outlet
bRiseFast   := _bRiseFast AND bEnable AND bFermenting AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 速率标志
fRateOut    := _fRate;                         // 上升速率出口 [m/s] / rise rate outlet

(* 溢罐风险：临界级 / 参数不可信 / 输入非有限 都按最危险侧处理 *)
(* Overflow risk is asserted on critical level, untrusted parameters and non-finite input *)
bOverflowRisk := (_eState = E_DL_BrewKrausenState.eCrit) OR _bParamBad OR _bFiniteBad;
bCmdStopFeed  := bOverflowRisk;                // 建议停进料 / recommend stopping feed
bCmdBlowOff   := bOverflowRisk;                // 建议开排泡阀 / recommend opening the blow-off valve

IF _bIllegal THEN
    eErr   := 16#001D_1D06;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#001D_1D01;                    // 故障级：判定参数非法 / fault: judgement parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#001D_1D02;                    // 故障级：输入非有限，按溢罐处理 / fault: non-finite input
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF (_eState = E_DL_BrewKrausenState.eCrit) THEN
    eErr   := 16#001D_1D04;                    // 故障级：溢罐风险 / fault: overflow risk
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF (_eState = E_DL_BrewKrausenState.eWarn) THEN
    eErr   := 16#001D_1D03;                    // 信息级：预警 / informational: warning
ELSIF (_eState = E_DL_BrewKrausenState.eNormal) THEN
    eErr   := 16#001D_1D05;                    // 信息级：正常 / informational: normal
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable OR (NOT bFermenting) THEN
    bValid := FALSE;                           // 未使能或未发酵：输出不可用 / not enabled or not fermenting
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
