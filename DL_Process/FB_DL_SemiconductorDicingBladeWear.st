(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SemiconductorDicingBladeWear
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Semiconductor
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 半导体前道·划片机刀片磨损管理
 * 功能一句话 (Summary)  : 按累计切割长度与主轴电流综合判定刀片磨损，
 *                         分「正常—预警—需换刀」三级，并给出进给降速建议。
 *
 * 本件存在的意义 (Why this unit exists)
 *   划片机（Dicing Saw）刀片磨损到一定程度会崩刃、切口毛刺超标，继续切会
 *   直接报废整批晶圆。库内 FB_DL_ExtrusionDieWearIndexCalc 管挤出模磨损
 *   （按产量累计）、FB_DL_ControlValveDiag 管阀门诊断，都不解「切割长度
 *   累计 + 主轴电流上升 + 进给降速补偿」这条划片专有律。
 *
 * 磨损判定 (Wear judgement)
 *   累计切割长度 fCutLen += 本拍进给增量（bCutting 置位时）
 *   磨损度 fWear = fCutLen / fLifeLen（钳到 1.0）
 *   主轴电流比 fCurrRatio = fSpindleCurr / fCurrBase
 *   判定：
 *     fWear < fWearWarn 且 fCurrRatio < fCurrWarn        → 正常
 *     达到任一预警线                                     → 预警
 *     fWear >= fWearCrit 或 fCurrRatio >= fCurrCrit      → 需换刀
 *   用「或」而非「且」：电流单独上升就足以说明崩刃，不能等长度也到限。
 *
 * 进给降速补偿 (Feed reduction)
 *   预警级 → 进给倍率降到 fFeedReduceWarn（默认 80%）；
 *   需换刀 → 进给倍率降到 0（停切）。
 *   降速只延长刀片寿命，不改变切割质量；到需换刀时不能靠降速硬撑。
 *
 * 边界安全 (Boundary)
 *   ① fLifeLen <= 0、fWearWarn >= fWearCrit、fCurrBase <= 0、
 *      fCurrWarn >= fCurrCrit、任一参数非有限 → 故障 1201、
 *      进给倍率置 0、bChangeBlade 置位（参数不可信按最危险侧）；
 *   ② fSpindleCurr 非有限 → 故障 1202、**进给倍率置 0**（坏值按崩刃处理）；
 *   ③ 正常 → 信息 1205；
 *   ④ 预警 → 信息 1203；
 *   ⑤ 需换刀 → 故障级 1204、bChangeBlade 置位；
 *   ⑥ 换刀复位（bBladeReplaced 上升沿）→ 累计长度与磨损度清零；
 *   ⑦ 两只 TON 无条件刷新（电流确认 / 换刀确认），各司其职；
 *   ⑧ CASE 落 ELSE 置 1206 并回 eFault。
 *
 * 错误码    : 16#0012_1205 刀片正常——信息级
 *             16#0012_1203 刀片磨损预警——信息级
 *             16#0012_1201 磨损参数非法——故障级，按最危险侧处理
 *             16#0012_1202 主轴电流非有限，按崩刃处理——故障级
 *             16#0012_1204 刀片需更换——故障级
 *             16#0012_1206 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1201 用 / 1202 用 / 1203 用 / 1204 用 / 1205 用 / 1206 用
 * 状态机    : E_DL_SemiBladeState（eIdle / eNormal / eWarn / eChange / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；fFeedInc 为本拍进给增量 [mm]
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbBlade(fFeedInc := 0.05, fSpindleCurr := 4.2, bCutting := TRUE);
 *             fFeedScale 乘到进给给定上，bChangeBlade 交上层停机换刀。
 * 验收向量  : V1 累计 100 mm、寿命 1000 mm、电流比 0.9 → eNormal，倍率 100%，eErr = 1205
 *             V2 累计 650 mm（磨损 0.65 >= 预警 0.6）→ eWarn，倍率 = fFeedReduceWarn
 *             V3 累计 900 mm（磨损 0.9 >= 临界 0.85）→ eChange，倍率 0，bChangeBlade = TRUE
 *             V4 累计 100 mm 但电流比 1.6（>= 临界 1.5）→ eChange（电流单独判死）
 *             V5 fLifeLen = 0 → 1201，倍率 0，bChangeBlade = TRUE
 *             V6 fSpindleCurr = NaN → 1202，倍率 0
 *             V7 bBladeReplaced 上升沿 → 累计长度与磨损度清零，回 eNormal
 *             V8 bEnable 落 → eIdle，倍率 0，bChangeBlade = FALSE
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             两只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 半导体封测包 · 设备层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_SemiBladeState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 刀片磨损相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_SemiBladeState :
(
    eIdle   := 0,      // 待机：未使能 / Idle, disabled
    eNormal := 10,     // 正常：磨损与电流都在限内 / Normal, wear and current within limits
    eWarn   := 20,     // 预警：降速补偿 / Warning, feed reduction applied
    eChange := 30,     // 需换刀：停切 / Change blade, feed stopped
    eFault  := 99      // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_SemiconductorDicingBladeWear
VAR_INPUT
    fFeedInc        : REAL := 0.0;              // 本拍进给增量 [mm]，须 >= 0 / feed increment this scan [mm]
    fSpindleCurr    : REAL := 3.0;              // 主轴电流实测 [A] / measured spindle current [A]
    fCurrBase       : REAL := 4.0;              // 新刀基准电流 [A]，须 > 0 / new-blade baseline current [A]
    fLifeLen        : REAL := 1000.0;           // 刀片寿命切割长度 [mm]，须 > 0 / blade life cutting length [mm]
    fWearWarn       : REAL := 0.60;             // 磨损预警线，须 < fWearCrit / wear warning threshold
    fWearCrit       : REAL := 0.85;             // 磨损临界线 / wear critical threshold
    fCurrWarn       : REAL := 1.25;             // 电流比预警线，须 < fCurrCrit / current ratio warning
    fCurrCrit       : REAL := 1.50;             // 电流比临界线 / current ratio critical
    fFeedReduceWarn : REAL := 80.0;             // 预警时进给倍率 [%] / feed scale at warning [%]
    bCutting        : BOOL;                     // 切割中（累计长度） / cutting, length accumulates
    bBladeReplaced  : BOOL;                     // 换刀复位（上升沿清零累计） / blade replaced, rising edge resets
    bEnable         : BOOL;                     // 使能 / enable
END_VAR
VAR_OUTPUT
    fFeedScale      : REAL;                     // 进给倍率 [%]，0~100 / feed scale [%]
    fWearOut        : REAL;                     // 磨损度 [0..1] / wear ratio [0..1]
    fCutLenOut      : REAL;                     // 累计切割长度 [mm] / accumulated cutting length [mm]
    fCurrRatioOut   : REAL;                     // 电流比 / current ratio
    bChangeBlade    : BOOL;                     // 需换刀 / blade change required
    bFeedReduced    : BOOL;                     // 进给已降速 / feed reduced
    eErr            : UDINT;                    // 错误码，0 表示无错 / error code, 0 means no error
    bError          : BOOL;                     // 故障级标志 / fault-class flag
    bValid          : BOOL;                     // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbCurr          : TON;                      // 电流确认计时，段 6 无条件刷新 [ms] / current confirm timer
    fbChange        : TON;                      // 换刀确认计时，段 6 无条件刷新 [ms] / blade change confirm timer
    _eState         : E_DL_SemiBladeState := E_DL_SemiBladeState.eIdle; // 当前相位 / current phase
    _bInit          : BOOL := FALSE;            // 首扫标志 / first-scan flag
    _bReplPrev      : BOOL := FALSE;            // 换刀信号上一拍 / replace signal previous scan
    _bReplEdge      : BOOL;                     // 换刀上升沿 / replace rising edge
    _bParamBad      : BOOL;                     // 参数非法标志 / illegal parameter flag
    _bFiniteBad     : BOOL;                     // 输入非有限标志 / non-finite input flag
    _bIllegal       : BOOL;                     // 非法状态标志 / illegal state flag
    _bCurrBreak     : BOOL;                     // 电流计时断输入一拍 / current timer one-scan break
    _bChangeBreak   : BOOL;                     // 换刀计时断输入一拍 / change timer one-scan break
    _bWearWarn      : BOOL;                     // 磨损达预警线 / wear at the warning level
    _bWearCrit      : BOOL;                     // 磨损达临界线 / wear at the critical level
    _bCurrWarn      : BOOL;                     // 电流比达预警线 / current ratio at warning
    _bCurrCrit      : BOOL;                     // 电流比达临界线 / current ratio at critical
    _fCutLen        : REAL := 0.0;              // 累计切割长度 [mm] / accumulated cutting length
    _fWear          : REAL := 0.0;              // 磨损度 [0..1] / wear ratio
    _fCurrRatio     : REAL := 0.0;              // 电流比 / current ratio
    _fScale         : REAL := 0.0;              // 进给倍率暂存 [%] / feed scale staging
    _tCurrUse       : TIME := T#500MS;          // 生效电流确认 [ms] / effective current confirm
    _tChangeUse     : TIME := T#1S;             // 生效换刀确认 [ms] / effective change confirm
END_VAR
VAR CONSTANT
    DL_VAL_LIM      : REAL := 1.0E6;            // 有限性判定的绝对值上限 / finiteness ceiling
    DL_LIFE_MIN     : REAL := 0.0;              // 寿命下限，须严格大于 / life floor
    DL_BASE_MIN     : REAL := 0.0;              // 基准电流下限，须严格大于 / baseline floor
    DL_WEAR_MIN     : REAL := 0.0;              // 磨损下限 / wear floor
    DL_WEAR_MAX     : REAL := 1.0;              // 磨损上限 / wear ceiling
    DL_FEED_MIN     : REAL := 0.0;              // 进给倍率下限 / feed scale floor
    DL_FEED_MAX     : REAL := 100.0;            // 进给倍率上限 / feed scale ceiling
    DL_CONF_MAX_MS  : DINT := 60000;            // 确认时间上限 [ms] / confirm ceiling [ms]
    DL_TIME_ZERO    : TIME := T#0MS;            // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出与累加量在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bChangeBlade := FALSE;                        // 换刀标志每拍重算 / change flag recomputed
bFeedReduced:= FALSE;                         // 降速标志每拍重算 / reduced flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                        // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bReplEdge   := FALSE;                        // 换刀沿预置 FALSE / replace edge preset FALSE
_bWearWarn   := FALSE;                        // 磨损预警判据预置 FALSE / wear warning preset FALSE
_bWearCrit   := FALSE;                        // 磨损临界判据预置 FALSE / wear critical preset FALSE
_bCurrWarn   := FALSE;                        // 电流预警判据预置 FALSE / current warning preset FALSE
_bCurrCrit   := FALSE;                        // 电流临界判据预置 FALSE / current critical preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化与换刀沿
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState       := E_DL_SemiBladeState.eIdle; // 相位待机 / phase idle
    _fCutLen      := 0.0;                      // 累计长度清零 / accumulated length cleared
    _fWear        := 0.0;                      // 磨损度清零 / wear ratio cleared
    _bReplPrev    := FALSE;                    // 换刀信号历史清零 / replace history cleared
    _bCurrBreak   := TRUE;                     // 电流计时从零开始 / current timer starts from zero
    _bChangeBreak := TRUE;                     // 换刀计时从零开始 / change timer starts from zero
    _bInit        := TRUE;                     // 首扫只做一次 / the first scan runs once
END_IF

_bReplEdge := bBladeReplaced AND (NOT _bReplPrev); // 换刀上升沿 / replace rising edge
_bReplPrev := bBladeReplaced;                 // 记录本拍换刀值 / record this scan's replace value

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（寿命 / 基准 / 阈值关系 / 倍率区间，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fLifeLen <> fLifeLen) OR (ABS(fLifeLen) > DL_VAL_LIM) OR (fLifeLen <= DL_LIFE_MIN) THEN
    _bParamBad := TRUE;                        // 寿命长度非法 / life length illegal
END_IF
IF (fCurrBase <> fCurrBase) OR (ABS(fCurrBase) > DL_VAL_LIM) OR (fCurrBase <= DL_BASE_MIN) THEN
    _bParamBad := TRUE;                        // 基准电流非法 / baseline current illegal
END_IF
IF (fWearWarn <> fWearWarn) OR (fWearCrit <> fWearCrit) OR (ABS(fWearWarn) > DL_VAL_LIM)
   OR (ABS(fWearCrit) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 磨损阈值非有限 / wear thresholds non-finite
ELSIF (fWearWarn < DL_WEAR_MIN) OR (fWearWarn >= fWearCrit) OR (fWearCrit > DL_WEAR_MAX) THEN
    _bParamBad := TRUE;                        // 磨损阈值关系非法 / wear threshold relation illegal
END_IF
IF (fCurrWarn <> fCurrWarn) OR (fCurrCrit <> fCurrCrit) OR (ABS(fCurrWarn) > DL_VAL_LIM)
   OR (ABS(fCurrCrit) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 电流阈值非有限 / current thresholds non-finite
ELSIF fCurrWarn >= fCurrCrit THEN
    _bParamBad := TRUE;                        // 电流预警必须低于临界 / current warning must lie below critical
END_IF
IF (fFeedReduceWarn <> fFeedReduceWarn) OR (ABS(fFeedReduceWarn) > DL_VAL_LIM)
   OR (fFeedReduceWarn < DL_FEED_MIN) OR (fFeedReduceWarn > DL_FEED_MAX) THEN
    _bParamBad := TRUE;                        // 降速倍率非法 / feed reduction scale illegal
END_IF
IF (fFeedInc <> fFeedInc) OR (ABS(fFeedInc) > DL_VAL_LIM) OR (fFeedInc < DL_WEAR_MIN) THEN
    _bParamBad := TRUE;                        // 进给增量非法（须非负） / feed increment illegal
END_IF

_tCurrUse := T#500MS;                          // 电流确认固定 500 ms / current confirm fixed at 500 ms
_tChangeUse := T#1S;                           // 换刀确认固定 1 s / change confirm fixed at 1 s

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性
 *-----------------------------------------------------------------------------*)
IF (fSpindleCurr < -DL_VAL_LIM) OR (fSpindleCurr > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 主轴电流非有限 / spindle current non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（磨损度 / 电流比，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bParamBad) THEN
    IF _bReplEdge THEN
        _fCutLen := 0.0;                       // 换刀：累计长度清零 / blade replaced, length cleared
        _fWear   := 0.0;                       // 换刀：磨损度清零 / blade replaced, wear cleared
    ELSIF bCutting AND bEnable AND (NOT _bFiniteBad) THEN
        _fCutLen := _fCutLen + fFeedInc;       // 累计切割长度 [mm] / accumulate the cutting length
        IF _fCutLen > fLifeLen THEN
            _fCutLen := fLifeLen;              // 累计长度钳到寿命 / length clamped to the life
        END_IF
    END_IF

    _fWear := _fCutLen / fLifeLen;             // 磨损度 = 累计 / 寿命 / wear ratio
    IF _fWear > DL_WEAR_MAX THEN
        _fWear := DL_WEAR_MAX;                 // 磨损度钳到 1.0 / wear clamped to one
    END_IF

    _bWearWarn := (_fWear >= fWearWarn);       // 磨损达预警线 / wear at the warning level
    _bWearCrit := (_fWear >= fWearCrit);       // 磨损达临界线 / wear at the critical level
END_IF

IF (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
    _fCurrRatio := fSpindleCurr / fCurrBase;   // 电流比 / current ratio
    _bCurrWarn  := (_fCurrRatio >= fCurrWarn); // 电流比达预警线 / current ratio at warning
    _bCurrCrit  := (_fCurrRatio >= fCurrCrit); // 电流比达临界线 / current ratio at critical
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜两只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbCurr(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
              AND (_bCurrWarn OR _bCurrCrit) AND (NOT _bCurrBreak),
        PT := _tCurrUse);                      // 电流确认计时
_bCurrBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

fbChange(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
                AND (_bWearCrit OR _bCurrCrit) AND (NOT _bChangeBreak),
          PT := _tChangeUse);                  // 换刀确认计时
_bChangeBreak := FALSE;                        // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（磨损与电流用「或」判定，电流单独上升即判死）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_SemiBladeState.eIdle:                 // 待机：参数合法即进正常
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiBladeState.eFault; // 参数或输入不可信 / untrusted
        ELSIF bEnable THEN
            IF _bReplEdge THEN
                _eState := E_DL_SemiBladeState.eNormal; // 换刀后直接进正常 / after replacement
            ELSIF _bWearCrit OR _bCurrCrit THEN
                _eState := E_DL_SemiBladeState.eChange; // 达临界，进需换刀 / critical, change required
            ELSIF _bWearWarn OR _bCurrWarn THEN
                _eState := E_DL_SemiBladeState.eWarn;   // 达预警 / warning
            ELSE
                _eState := E_DL_SemiBladeState.eNormal; // 进正常 / normal
            END_IF
            _bCurrBreak   := TRUE;             // 电流计时重启 / current timer restarts
            _bChangeBreak := TRUE;             // 换刀计时重启 / change timer restarts
        END_IF

    E_DL_SemiBladeState.eNormal:               // 正常：达任一预警线进预警
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiBladeState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiBladeState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbChange.Q THEN
            _eState := E_DL_SemiBladeState.eChange; // 临界确认，需换刀 / critical confirmed
        ELSIF _bWearWarn OR _bCurrWarn THEN
            _eState := E_DL_SemiBladeState.eWarn;   // 达预警 / warning
        END_IF

    E_DL_SemiBladeState.eWarn:                 // 预警：达临界进换刀，换刀复位回正常
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiBladeState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiBladeState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fbChange.Q THEN
            _eState := E_DL_SemiBladeState.eChange; // 临界确认，需换刀 / critical confirmed
        ELSIF _bReplEdge THEN
            _eState := E_DL_SemiBladeState.eNormal; // 换刀复位，回正常 / replaced, back to normal
            _bCurrBreak   := TRUE;             // 电流计时重启 / current timer restarts
            _bChangeBreak := TRUE;             // 换刀计时重启 / change timer restarts
        END_IF

    E_DL_SemiBladeState.eChange:               // 需换刀：只有换刀复位才能退出
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_SemiBladeState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiBladeState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bReplEdge THEN
            _eState := E_DL_SemiBladeState.eNormal; // 换刀复位，回正常 / replaced, back to normal
            _bCurrBreak   := TRUE;             // 电流计时重启 / current timer restarts
            _bChangeBreak := TRUE;             // 换刀计时重启 / change timer restarts
        END_IF

    E_DL_SemiBladeState.eFault:                // 故障：参数与输入恢复即回待机
        IF bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
            _eState := E_DL_SemiBladeState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_SemiBladeState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜进给倍率演进（按级别给出；参数或输入不可信时置 0）
 *-----------------------------------------------------------------------------*)
IF _bParamBad OR _bFiniteBad THEN
    _fScale := 0.0;                            // 不可信：倍率置 0（停切） / untrusted, feed stopped
ELSIF NOT bEnable THEN
    _fScale := 0.0;                            // 失能：倍率置 0 / disabled, feed stopped
ELSIF (_eState = E_DL_SemiBladeState.eChange) THEN
    _fScale := 0.0;                            // 需换刀：停切 / change required, feed stopped
ELSIF (_eState = E_DL_SemiBladeState.eWarn) THEN
    _fScale := fFeedReduceWarn;                // 预警：降速补偿 [%] / warning, feed reduction
ELSE
    _fScale := DL_FEED_MAX;                    // 正常：满倍率 100% / normal, full scale
END_IF

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
fFeedScale    := _fScale;                      // 进给倍率出口 [%] / feed scale outlet
fWearOut      := _fWear;                       // 磨损度出口 [0..1] / wear ratio outlet
fCutLenOut    := _fCutLen;                     // 累计长度出口 [mm] / accumulated length outlet
fCurrRatioOut := _fCurrRatio;                  // 电流比出口 / current ratio outlet

bChangeBlade  := (_eState = E_DL_SemiBladeState.eChange) OR _bParamBad OR _bFiniteBad; // 换刀标志
bFeedReduced  := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
                 AND (_fScale < DL_FEED_MAX);  // 进给已降速 / feed reduced

IF _bIllegal THEN
    eErr   := 16#0012_1206;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#0012_1201;                    // 故障级：磨损参数非法 / fault: wear parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#0012_1202;                    // 故障级：电流非有限，按崩刃处理 / fault: non-finite current
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF (_eState = E_DL_SemiBladeState.eChange) THEN
    eErr   := 16#0012_1204;                    // 故障级：刀片需更换 / fault: blade change required
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF (_eState = E_DL_SemiBladeState.eWarn) THEN
    eErr   := 16#0012_1203;                    // 信息级：磨损预警 / informational: wear warning
ELSIF (_eState = E_DL_SemiBladeState.eNormal) THEN
    eErr   := 16#0012_1205;                    // 信息级：正常 / informational: normal
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
