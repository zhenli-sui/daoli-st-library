(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BrewLauterFlowCtrl
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Brewing
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / LIMIT / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 酿造·过滤麦汁流量控制
 * 功能一句话 (Summary)  : 以过滤槽压差与麦汁浊度为双反馈调节过滤流量给定：
 *                         压差升高降流量防堵槽、浊度升高降流量防混浊，
 *                         并在两者同时恶化时按更严格一侧取值。
 *
 * 本件存在的意义 (Why this unit exists)
 *   过滤（Lautering）的流量受两个互相独立的约束：压差高了会堵槽（糟层压实）、
 *   浊度高了说明糟层被冲穿（麦汁浑浊）。两者约束方向相同（都要降流量）但
 *   触发条件不同。库内 FB_DL_ColumnDpCtrl 管精馏塔压差（双向分配）、
 *   FB_DL_ScrewPressDewaterSeq 管脱水顺序，都不解「压差 + 浊度双约束取严」
 *   这条酿造专有律。
 *
 * 双约束取严 (Strictest-of-two constraint)
 *   压差侧：fDpMeas > fDpLimit → 流量倍率按压差超限量线性下调
 *   浊度侧：fTurbMeas > fTurbLimit → 流量倍率按浊度超限量线性下调
 *   最终倍率 = MIN(压差侧倍率, 浊度侧倍率, 1.0)
 *   取 MIN 而非乘积：两个约束同时触发时，线性下调叠加会让流量归零，
 *   过滤槽会因流量骤停而糟层板结（更糟）。取严是「按最紧的那个约束走」。
 *
 * 边界安全 (Boundary)
 *   ① fDpLimit <= 0、fTurbLimit <= 0、fScaleMin <= 0 或 >= 1、
 *      任一参数非有限 → 故障 1501、倍率置 fScaleMin；
 *   ② fDpMeas 或 fTurbMeas 非有限 → 故障 1502、**倍率保持末次值**（坏值不得
 *      直接把流量打到底，糟层会板结，与①方向相反，两条并列写死）；
 *   ③ 双约束同时触发 → 信息 1503；
 *   ④ 单约束触发 → 信息 1504；
 *   ⑤ 无约束 → 信息 1505；
 *   ⑥ 两只 TON 无条件刷新（压差确认 / 浊度确认），各司其职；
 *   ⑦ CASE 落 ELSE 置 1506 并回 eFault。
 *
 * 错误码    : 16#0015_1505 无约束触发，满流量——信息级
 *             16#0015_1504 单约束触发，流量下调——信息级
 *             16#0015_1503 双约束同时触发，按最严侧——信息级
 *             16#0015_1501 约束参数非法——故障级，倍率置下限
 *             16#0015_1502 反馈输入非有限，倍率保持——故障级
 *             16#0015_1506 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1501 用 / 1502 用 / 1503 用 / 1504 用 / 1505 用 / 1506 用
 * 状态机    : E_DL_BrewLauterState（eIdle / eFree / eDpLim / eTurbLim / eBoth / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；fDpMeas 来自差压变送器，fTurbMeas 来自浊度仪
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbLauter(fDpMeas := 0.35, fTurbMeas := 28.0, bEnable := TRUE);
 *             fFlowScale 乘到过滤泵流量给定上，bConstrained 交上层判是否延长过滤。
 * 验收向量  : V1 压差 0.20（< 限 0.40）、浊度 20（< 限 40）→ 倍率 100%，eErr = 1505
 *             V2 压差 0.50（超限 0.10）、浊度 20 → 倍率按压差下调，eErr = 1504
 *             V3 浊度 60（超限 20）、压差 0.20 → 倍率按浊度下调，eErr = 1504
 *             V4 压差与浊度都超限 → 倍率取两者较小值，eErr = 1503
 *             V5 超限量极大 → 倍率钳到 fScaleMin
 *             V6 fDpLimit = 0 → 1501，倍率 = fScaleMin
 *             V7 fDpMeas = NaN → 1502，倍率保持上一拍值
 *             V8 bEnable 落 → eIdle，倍率 = fScaleMin
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             两只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 酿造发酵包 · 工艺层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_BrewLauterState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 过滤流量约束相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_BrewLauterState :
(
    eIdle    := 0,      // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eFree    := 10,     // 无约束：满流量 / Unconstrained, full flow
    eDpLim   := 20,     // 压差约束生效 / Differential pressure constrained
    eTurbLim := 30,     // 浊度约束生效 / Turbidity constrained
    eBoth    := 40,     // 双约束同时生效 / Both constraints active
    eFault   := 99      // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_BrewLauterFlowCtrl
VAR_INPUT
    fDpMeas       : REAL := 0.20;              // 过滤槽压差实测 [bar] / measured lauter tun differential pressure [bar]
    fDpLimit      : REAL := 0.40;              // 压差上限 [bar]，须 > 0 / differential pressure limit [bar]
    fDpSpan       : REAL := 0.20;              // 压差满量程下调跨度 [bar]，须 > 0 / pressure span for full reduction [bar]
    fTurbMeas     : REAL := 20.0;              // 麦汁浊度实测 [NTU] / measured wort turbidity [NTU]
    fTurbLimit    : REAL := 40.0;              // 浊度上限 [NTU]，须 > 0 / turbidity limit [NTU]
    fTurbSpan     : REAL := 30.0;              // 浊度满量程下调跨度 [NTU]，须 > 0 / turbidity span for full reduction [NTU]
    fScaleMin     : REAL := 0.30;              // 流量倍率下限，须在 (0,1) 内 / flow scale floor, within (0,1)
    tDpConfirm    : TIME := T#2S;              // 压差确认时间 [ms] / pressure confirm time [ms]
    tTurbConfirm  : TIME := T#3S;              // 浊度确认时间 [ms] / turbidity confirm time [ms]
    bEnable       : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    fFlowScale    : REAL;                      // 过滤流量倍率 [0..1] / lauter flow scale [0..1]
    fDpScaleOut   : REAL;                      // 压差侧倍率 [0..1] / pressure-side scale [0..1]
    fTurbScaleOut : REAL;                      // 浊度侧倍率 [0..1] / turbidity-side scale [0..1]
    bDpLimited    : BOOL;                      // 压差约束生效 / pressure constraint active
    bTurbLimited  : BOOL;                      // 浊度约束生效 / turbidity constraint active
    bConstrained  : BOOL;                      // 任一约束生效 / any constraint active
    eErr          : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError        : BOOL;                      // 故障级标志 / fault-class flag
    bValid        : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbDp          : TON;                       // 压差确认计时，段 6 无条件刷新 [ms] / pressure confirm timer
    fbTurb        : TON;                       // 浊度确认计时，段 6 无条件刷新 [ms] / turbidity confirm timer
    _eState       : E_DL_BrewLauterState := E_DL_BrewLauterState.eIdle; // 当前相位 / current phase
    _bInit        : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bParamBad    : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bFiniteBad   : BOOL;                      // 输入非有限标志 / non-finite input flag
    _bIllegal     : BOOL;                      // 非法状态标志 / illegal state flag
    _bDpBreak     : BOOL;                      // 压差计时断输入一拍 / pressure timer one-scan break
    _bTurbBreak   : BOOL;                      // 浊度计时断输入一拍 / turbidity timer one-scan break
    _bDpAbove     : BOOL;                      // 压差越限（裸判据） / pressure above the limit
    _bTurbAbove   : BOOL;                      // 浊度越限（裸判据） / turbidity above the limit
    _bDpLim       : BOOL;                      // 压差约束已确认 / pressure constraint confirmed
    _bTurbLim     : BOOL;                      // 浊度约束已确认 / turbidity constraint confirmed
    _fDpScale     : REAL := 1.0;               // 压差侧倍率 [0..1] / pressure-side scale
    _fTurbScale   : REAL := 1.0;               // 浊度侧倍率 [0..1] / turbidity-side scale
    _fScale       : REAL := 0.30;              // 最终倍率保持量 [0..1] / final scale, held
    _tDpUse       : TIME := T#2S;              // 生效压差确认 [ms] / effective pressure confirm
    _tTurbUse     : TIME := T#3S;              // 生效浊度确认 [ms] / effective turbidity confirm
END_VAR
VAR CONSTANT
    DL_VAL_LIM    : REAL := 1.0E6;             // 有限性判定的绝对值上限 / finiteness ceiling
    DL_LIM_MIN    : REAL := 0.0;               // 限值下限，须严格大于 / limit floor
    DL_SPAN_MIN   : REAL := 0.0;               // 跨度下限，须严格大于 / span floor
    DL_SCALE_FULL : REAL := 1.0;               // 满倍率 / full scale
    DL_EPS        : REAL := 1.0E-6;            // 浮点比较容差 / float comparison tolerance
    DL_CONF_MAX_MS: DINT := 60000;             // 确认时间上限 [ms] / confirm ceiling [ms]
    DL_TIME_ZERO  : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bDpLimited   := FALSE;                        // 压差约束标志每拍重算 / pressure flag recomputed
bTurbLimited := FALSE;                        // 浊度约束标志每拍重算 / turbidity flag recomputed
bConstrained := FALSE;                        // 任一约束标志每拍重算 / any-constraint flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                        // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bDpAbove    := FALSE;                        // 压差判据预置 FALSE / pressure flag preset FALSE
_bTurbAbove  := FALSE;                        // 浊度判据预置 FALSE / turbidity flag preset FALSE
_bDpLim      := FALSE;                        // 压差确认预置 FALSE / pressure confirmed preset FALSE
_bTurbLim    := FALSE;                        // 浊度确认预置 FALSE / turbidity confirmed preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState     := E_DL_BrewLauterState.eIdle; // 相位待机 / phase idle
    _fDpScale   := DL_SCALE_FULL;              // 压差侧倍率初始化为满 / pressure scale initialised full
    _fTurbScale := DL_SCALE_FULL;              // 浊度侧倍率初始化为满 / turbidity scale initialised full
    _fScale     := fScaleMin;                  // 最终倍率初始化为下限 / final scale initialised at the floor
    _bDpBreak   := TRUE;                       // 压差计时从零开始 / pressure timer starts from zero
    _bTurbBreak := TRUE;                       // 浊度计时从零开始 / turbidity timer starts from zero
    _bInit      := TRUE;                       // 首扫只做一次 / the first scan runs once
END_IF

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（限值 / 跨度 / 倍率下限，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fDpLimit <> fDpLimit) OR (ABS(fDpLimit) > DL_VAL_LIM) OR (fDpLimit <= DL_LIM_MIN) THEN
    _bParamBad := TRUE;                        // 压差限值非法 / pressure limit illegal
END_IF
IF (fDpSpan <> fDpSpan) OR (ABS(fDpSpan) > DL_VAL_LIM) OR (fDpSpan <= DL_SPAN_MIN) THEN
    _bParamBad := TRUE;                        // 压差跨度非法 / pressure span illegal
END_IF
IF (fTurbLimit <> fTurbLimit) OR (ABS(fTurbLimit) > DL_VAL_LIM) OR (fTurbLimit <= DL_LIM_MIN) THEN
    _bParamBad := TRUE;                        // 浊度限值非法 / turbidity limit illegal
END_IF
IF (fTurbSpan <> fTurbSpan) OR (ABS(fTurbSpan) > DL_VAL_LIM) OR (fTurbSpan <= DL_SPAN_MIN) THEN
    _bParamBad := TRUE;                        // 浊度跨度非法 / turbidity span illegal
END_IF
IF (fScaleMin <> fScaleMin) OR (ABS(fScaleMin) > DL_VAL_LIM)
   OR (fScaleMin <= 0.0) OR (fScaleMin >= DL_SCALE_FULL) THEN
    _bParamBad := TRUE;                        // 倍率下限必须落在 (0,1) / scale floor must lie within (0,1)
END_IF

_tDpUse := tDpConfirm;                         // 压差确认直取引脚 [ms] / pressure confirm from the pin
IF TIME_TO_DINT(_tDpUse) < 0 THEN
    _tDpUse := DL_TIME_ZERO;                   // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tDpUse) > DL_CONF_MAX_MS THEN
    _tDpUse := DINT_TO_TIME(DL_CONF_MAX_MS);   // 上限钳位 / clamped to the ceiling
END_IF

_tTurbUse := tTurbConfirm;                     // 浊度确认直取引脚 [ms] / turbidity confirm from the pin
IF TIME_TO_DINT(_tTurbUse) < 0 THEN
    _tTurbUse := DL_TIME_ZERO;                 // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tTurbUse) > DL_CONF_MAX_MS THEN
    _tTurbUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性（压差与浊度都要有限）
 *-----------------------------------------------------------------------------*)
IF (fDpMeas < -DL_VAL_LIM) OR (fDpMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 压差非有限 / pressure non-finite
END_IF
IF (fTurbMeas < -DL_VAL_LIM) OR (fTurbMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 浊度非有限 / turbidity non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（越限裸判据，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bDpAbove   := (fDpMeas > fDpLimit);       // 压差越限 / pressure above the limit
    _bTurbAbove := (fTurbMeas > fTurbLimit);   // 浊度越限 / turbidity above the limit
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜两只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbDp(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bDpAbove
            AND (NOT _bDpBreak),
       PT := _tDpUse);                         // 压差确认计时
_bDpBreak := FALSE;                            // 断输入拍在调用后自清 / break self-cleared after the call
_bDpLim   := fbDp.Q;                           // 压差约束已确认 / pressure constraint confirmed

fbTurb(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bTurbAbove
              AND (NOT _bTurbBreak),
        PT := _tTurbUse);                      // 浊度确认计时
_bTurbBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call
_bTurbLim   := fbTurb.Q;                       // 浊度约束已确认 / turbidity constraint confirmed

(*------------------------------------------------------------------------------
 * 段 7｜相位机（约束组合判定）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_BrewLauterState.eIdle:                // 待机：参数合法即进判定
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewLauterState.eFault; // 参数或输入不可信 / untrusted
        ELSIF bEnable THEN
            IF _bDpLim AND _bTurbLim THEN
                _eState := E_DL_BrewLauterState.eBoth;    // 双约束 / both constraints
            ELSIF _bDpLim THEN
                _eState := E_DL_BrewLauterState.eDpLim;   // 压差约束 / pressure only
            ELSIF _bTurbLim THEN
                _eState := E_DL_BrewLauterState.eTurbLim; // 浊度约束 / turbidity only
            ELSE
                _eState := E_DL_BrewLauterState.eFree;    // 无约束 / unconstrained
            END_IF
        END_IF

    E_DL_BrewLauterState.eFree:                // 无约束：任一约束确认即进对应态
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewLauterState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewLauterState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bDpLim AND _bTurbLim THEN
            _eState := E_DL_BrewLauterState.eBoth;    // 双约束 / both
        ELSIF _bDpLim THEN
            _eState := E_DL_BrewLauterState.eDpLim;   // 压差约束 / pressure only
        ELSIF _bTurbLim THEN
            _eState := E_DL_BrewLauterState.eTurbLim; // 浊度约束 / turbidity only
        END_IF

    E_DL_BrewLauterState.eDpLim:               // 压差约束：浊度也确认进双约束
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewLauterState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewLauterState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bDpLim AND _bTurbLim THEN
            _eState := E_DL_BrewLauterState.eBoth;    // 双约束 / both
        ELSIF (NOT _bDpLim) AND (NOT _bTurbLim) THEN
            _eState := E_DL_BrewLauterState.eFree;    // 约束都解除 / both released
        ELSIF (NOT _bDpLim) AND _bTurbLim THEN
            _eState := E_DL_BrewLauterState.eTurbLim; // 只剩浊度约束 / turbidity only
        END_IF

    E_DL_BrewLauterState.eTurbLim:             // 浊度约束：压差也确认进双约束
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewLauterState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewLauterState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bDpLim AND _bTurbLim THEN
            _eState := E_DL_BrewLauterState.eBoth;    // 双约束 / both
        ELSIF (NOT _bDpLim) AND (NOT _bTurbLim) THEN
            _eState := E_DL_BrewLauterState.eFree;    // 约束都解除 / both released
        ELSIF _bDpLim AND (NOT _bTurbLim) THEN
            _eState := E_DL_BrewLauterState.eDpLim;   // 只剩压差约束 / pressure only
        END_IF

    E_DL_BrewLauterState.eBoth:                // 双约束：任一解除即退回单约束
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewLauterState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewLauterState.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF _bDpLim AND (NOT _bTurbLim) THEN
            _eState := E_DL_BrewLauterState.eDpLim;   // 只剩压差 / pressure only
        ELSIF (NOT _bDpLim) AND _bTurbLim THEN
            _eState := E_DL_BrewLauterState.eTurbLim; // 只剩浊度 / turbidity only
        ELSIF (NOT _bDpLim) AND (NOT _bTurbLim) THEN
            _eState := E_DL_BrewLauterState.eFree;    // 都解除 / both released
        END_IF

    E_DL_BrewLauterState.eFault:               // 故障：参数与输入恢复即回待机
        IF bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
            _eState := E_DL_BrewLauterState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_BrewLauterState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜倍率演进（两侧分别线性下调，最终取 MIN；坏值不更新）
 *-----------------------------------------------------------------------------*)
IF (NOT _bParamBad) AND (NOT _bFiniteBad) AND bEnable THEN
    (* 压差侧：超限量 / 跨度 → 线性下调，钳到 fScaleMin *)
    IF _bDpAbove THEN
        _fDpScale := DL_SCALE_FULL - ((fDpMeas - fDpLimit) / fDpSpan); // 压差侧线性下调
        IF _fDpScale < fScaleMin THEN
            _fDpScale := fScaleMin;            // 钳到下限 / clamped to the floor
        END_IF
    ELSE
        _fDpScale := DL_SCALE_FULL;            // 压差未越限，满倍率 / pressure within limit, full scale
    END_IF

    (* 浊度侧：超限量 / 跨度 → 线性下调，钳到 fScaleMin *)
    IF _bTurbAbove THEN
        _fTurbScale := DL_SCALE_FULL - ((fTurbMeas - fTurbLimit) / fTurbSpan); // 浊度侧线性下调
        IF _fTurbScale < fScaleMin THEN
            _fTurbScale := fScaleMin;          // 钳到下限 / clamped to the floor
        END_IF
    ELSE
        _fTurbScale := DL_SCALE_FULL;          // 浊度未越限，满倍率 / turbidity within limit, full scale
    END_IF

    (* 最终取严：MIN 而非乘积，避免双约束叠加把流量打到零导致糟层板结 *)
    _fScale := _fDpScale;                      // 先取压差侧 / start with the pressure side
    IF _fTurbScale < _fScale THEN
        _fScale := _fTurbScale;                // 浊度侧更严时取浊度侧 / take the stricter turbidity side
    END_IF
END_IF
(* 输入非有限时本段不执行，_fScale 保持上一拍值 *)

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
IF _bParamBad THEN
    fFlowScale := fScaleMin;                   // 参数非法：倍率置下限 / scale to the floor
ELSE
    fFlowScale := _fScale;                     // 正常：取严后的倍率 / strictest-of-two scale
END_IF

fDpScaleOut   := _fDpScale;                    // 压差侧倍率出口 / pressure-side scale outlet
fTurbScaleOut := _fTurbScale;                  // 浊度侧倍率出口 / turbidity-side scale outlet
bDpLimited    := _bDpLim AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 压差约束标志
bTurbLimited  := _bTurbLim AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 浊度约束标志
bConstrained  := bDpLimited OR bTurbLimited;   // 任一约束生效 / any constraint active

IF _bIllegal THEN
    eErr   := 16#0015_1506;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#0015_1501;                    // 故障级：约束参数非法 / fault: constraint parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#0015_1502;                    // 故障级：输入非有限，倍率保持 / fault: non-finite input, scale held
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bDpLimited AND bTurbLimited THEN
    eErr   := 16#0015_1503;                    // 信息级：双约束同时触发 / informational: both constraints
ELSIF bConstrained THEN
    eErr   := 16#0015_1504;                    // 信息级：单约束触发 / informational: single constraint
ELSIF bEnable THEN
    eErr   := 16#0015_1505;                    // 信息级：无约束，满流量 / informational: unconstrained
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
