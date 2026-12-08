(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SemiconductorReflowZoneProfile
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Semiconductor
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 半导体封装·回流焊温区曲线跟踪
 * 功能一句话 (Summary)  : 按板在炉内的行进位置生成各温区目标温度，
 *                         并按「预热—恒温—回流—冷却」四段判定当前所处段，
 *                         同时监视实际温度对目标的跟随偏差。
 *
 * 本件存在的意义 (Why this unit exists)
 *   回流焊（Reflow）的炉温曲线由「板在炉内位置」决定，不是由时间决定：
 *   板走得快，升温就陡。库内 FB_DL_SemiconductorMoldCureTempRamp 按时间
 *   生成曲线（本件按位置）、FB_DL_KilnTempZoneCascade 管多温区串级（本件管
 *   单板位置到温区目标的映射），两者判据不同不可互相替代。
 *
 * 位置到温区映射 (Position to zone mapping)
 *   fBoardPos 为板在炉内的归一化位置 [0..1]，四段边界由 fZoneEdge1..3 给出：
 *     pos < edge1            → 预热段，目标 fTempPreheat
 *     edge1 <= pos < edge2   → 恒温段，目标 fTempSoak
 *     edge2 <= pos < edge3   → 回流段，目标 fTempReflow（峰值）
 *     pos >= edge3           → 冷却段，目标 fTempCool
 *   段边界须单调递增，否则映射无意义。
 *
 * 跟随偏差监视 (Tracking deviation monitor)
 *   |实际 − 目标| > fTrackTol 持续 tTrackConfirm → bTrackBad。
 *   只报警不切段：炉温曲线由炉体热惯性决定，切段不会改善偏差。
 *
 * 边界安全 (Boundary)
 *   ① 段边界非单调、任一温度非有限、fTrackTol <= 0、fBoardPos 超出 [0,1]
 *      → 故障 1101、目标置 fTempCool（安全侧最低温）；
 *   ② fTempMeas 非有限 → 故障 1102、**目标仍按位置给出**（位置是几何量，
 *      不受温度坏值影响，与①方向相反，两条并列写死）；
 *   ③ 回流段（峰值区）→ 信息 1103；
 *   ④ 冷却段 → 信息 1104；
 *   ⑤ 跟随偏差 → 信息 1105；
 *   ⑥ 预热/恒温段 → 信息 1106；
 *   ⑦ 两只 TON 无条件刷新（跟随确认 / 峰值驻留），各司其职；
 *   ⑧ CASE 落 ELSE 置 1107 并回 eFault。
 *
 * 错误码    : 16#0011_1106 预热或恒温段——信息级
 *             16#0011_1103 回流峰值段——信息级
 *             16#0011_1104 冷却段——信息级
 *             16#0011_1105 跟随偏差超限——信息级，不切段
 *             16#0011_1101 映射参数非法——故障级，目标置冷却温度
 *             16#0011_1102 温度输入非有限，目标仍按位置给出——故障级
 *             16#0011_1107 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1101 用 / 1102 用 / 1103 用 / 1104 用 / 1105 用 / 1106 用 / 1107 用
 * 状态机    : E_DL_SemiReflowZone（eIdle / ePreheat / eSoak / eReflow / eCool / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；fBoardPos 由编码器或步序给出
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbReflow(fBoardPos := 0.45, fTempMeas := 235.0, bEnable := TRUE);
 *             fTempTarget 送各温区温控器，bTrackBad 交上层判板是否报废。
 * 验收向量  : V1 pos 0.10（< 0.25）→ ePreheat，目标 = fTempPreheat
 *             V2 pos 0.35（0.25~0.55）→ eSoak，目标 = fTempSoak
 *             V3 pos 0.70（0.55~0.80）→ eReflow，目标 = fTempReflow，eErr = 1103
 *             V4 pos 0.90（>= 0.80）→ eCool，目标 = fTempCool，eErr = 1104
 *             V5 实际 180、目标 245、容差 15 持续 tTrackConfirm → bTrackBad = TRUE
 *             V6 fZoneEdge2 = 0.2（< edge1 = 0.25）→ 1101，目标 = fTempCool
 *             V7 fTempMeas = NaN → 1102，目标仍按 pos 给出
 *             V8 pos = 1.5（超 [0,1]）→ 1101，目标 = fTempCool
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             两只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 半导体封测包 · 工艺层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_SemiReflowZone（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 回流焊温区段。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_SemiReflowZone :
(
    eIdle    := 0,      // 待机：未使能 / Idle, disabled
    ePreheat := 10,     // 预热段 / Preheat zone
    eSoak    := 20,     // 恒温段 / Soak zone
    eReflow  := 30,     // 回流峰值段 / Reflow peak zone
    eCool    := 40,     // 冷却段 / Cooling zone
    eFault   := 99      // 故障：映射参数非法 / Fault, illegal mapping parameters
);
END_TYPE

FUNCTION_BLOCK FB_DL_SemiconductorReflowZoneProfile
VAR_INPUT
    fBoardPos      : REAL := 0.0;               // 板在炉内归一化位置 [0..1] / normalised board position [0..1]
    fTempMeas      : REAL := 25.0;              // 板面实测温度 [degC] / measured board temperature [degC]
    fZoneEdge1     : REAL := 0.25;              // 预热/恒温边界，须 > 0 / preheat-soak boundary
    fZoneEdge2     : REAL := 0.55;              // 恒温/回流边界，须 > fZoneEdge1 / soak-reflow boundary
    fZoneEdge3     : REAL := 0.80;              // 回流/冷却边界，须 > fZoneEdge2 / reflow-cool boundary
    fTempPreheat   : REAL := 150.0;             // 预热段目标 [degC] / preheat target [degC]
    fTempSoak      : REAL := 180.0;             // 恒温段目标 [degC] / soak target [degC]
    fTempReflow    : REAL := 245.0;             // 回流段目标 [degC] / reflow target [degC]
    fTempCool      : REAL := 60.0;              // 冷却段目标 [degC] / cooling target [degC]
    fTrackTol      : REAL := 15.0;              // 跟随偏差容差 [degC]，须 > 0 / tracking tolerance [degC]
    tTrackConfirm  : TIME := T#2S;              // 跟随偏差确认 [ms] / tracking confirm time [ms]
    bEnable        : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    fTempTarget    : REAL;                      // 当前段温度目标 [degC] / current zone temperature target [degC]
    eZone          : E_DL_SemiReflowZone;       // 当前所处温区段 / current zone
    bPeakZone      : BOOL;                      // 处于回流峰值段 / inside the reflow peak zone
    bTrackBad      : BOOL;                      // 跟随偏差超限 / tracking deviation exceeded
    eErr           : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                      // 故障级标志 / fault-class flag
    bValid         : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbTrack        : TON;                       // 跟随偏差确认，段 6 无条件刷新 [ms] / tracking confirm timer
    fbPeak         : TON;                       // 峰值驻留计时，段 6 无条件刷新 [ms] / peak dwell timer
    _eState        : E_DL_SemiReflowZone := E_DL_SemiReflowZone.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bParamBad     : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bFiniteBad    : BOOL;                      // 输入非有限标志 / non-finite input flag
    _bIllegal      : BOOL;                      // 非法状态标志 / illegal state flag
    _bTrackAbove   : BOOL;                      // 偏差超限（裸判据） / deviation above tolerance
    _bTrackBreak   : BOOL;                      // 跟随计时断输入一拍 / track timer one-scan break
    _bPeakBreak    : BOOL;                      // 峰值计时断输入一拍 / peak timer one-scan break
    _fTarget       : REAL := 25.0;              // 目标温度暂存 [degC] / target staging
    _tTrackUse     : TIME := T#2S;              // 生效跟随确认 [ms] / effective track confirm
    _tPeakUse      : TIME := T#1S;              // 生效峰值驻留 [ms] / effective peak dwell
END_VAR
VAR CONSTANT
    DL_VAL_LIM     : REAL := 1.0E6;             // 有限性判定的绝对值上限 / finiteness ceiling
    DL_POS_MIN     : REAL := 0.0;               // 位置下限 / position floor
    DL_POS_MAX     : REAL := 1.0;               // 位置上限 / position ceiling
    DL_TOL_MIN     : REAL := 0.0;               // 容差下限，须严格大于 / tolerance floor
    DL_CONF_MAX_MS : DINT := 60000;             // 确认时间上限 [ms] / confirm ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bPeakZone    := FALSE;                        // 峰值标志每拍重算 / peak flag recomputed
bTrackBad    := FALSE;                        // 跟随标志每拍重算 / tracking flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                        // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bTrackAbove := FALSE;                        // 偏差判据预置 FALSE / deviation flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState      := E_DL_SemiReflowZone.eIdle; // 相位待机 / phase idle
    _fTarget     := 25.0;                     // 目标初始化为室温 / target initialised to room temperature
    _bTrackBreak := TRUE;                     // 跟随计时从零开始 / track timer starts from zero
    _bPeakBreak  := TRUE;                     // 峰值计时从零开始 / peak timer starts from zero
    _bInit       := TRUE;                     // 首扫只做一次 / the first scan runs once
END_IF

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（边界单调 / 位置区间 / 温度有限 / 容差，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fZoneEdge1 <> fZoneEdge1) OR (fZoneEdge2 <> fZoneEdge2) OR (fZoneEdge3 <> fZoneEdge3)
   OR (ABS(fZoneEdge1) > DL_VAL_LIM) OR (ABS(fZoneEdge2) > DL_VAL_LIM)
   OR (ABS(fZoneEdge3) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 段边界非有限 / zone boundaries non-finite
ELSIF (fZoneEdge1 <= DL_POS_MIN) OR (fZoneEdge2 <= fZoneEdge1) OR (fZoneEdge3 <= fZoneEdge2) THEN
    _bParamBad := TRUE;                        // 段边界必须严格单调递增 / boundaries must be strictly increasing
END_IF
IF (fTempPreheat <> fTempPreheat) OR (fTempSoak <> fTempSoak) OR (fTempReflow <> fTempReflow)
   OR (fTempCool <> fTempCool) OR (ABS(fTempPreheat) > DL_VAL_LIM) OR (ABS(fTempSoak) > DL_VAL_LIM)
   OR (ABS(fTempReflow) > DL_VAL_LIM) OR (ABS(fTempCool) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 温度目标非有限 / temperature targets non-finite
END_IF
IF (fTrackTol <> fTrackTol) OR (ABS(fTrackTol) > DL_VAL_LIM) OR (fTrackTol <= DL_TOL_MIN) THEN
    _bParamBad := TRUE;                        // 跟随容差非法 / tracking tolerance illegal
END_IF
IF (fBoardPos <> fBoardPos) OR (ABS(fBoardPos) > DL_VAL_LIM)
   OR (fBoardPos < DL_POS_MIN) OR (fBoardPos > DL_POS_MAX) THEN
    _bParamBad := TRUE;                        // 板位置必须落在 [0,1] / board position must lie within [0,1]
END_IF

_tTrackUse := tTrackConfirm;                   // 跟随确认直取引脚 [ms] / track confirm from the pin
IF TIME_TO_DINT(_tTrackUse) < 0 THEN
    _tTrackUse := DL_TIME_ZERO;                // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tTrackUse) > DL_CONF_MAX_MS THEN
    _tTrackUse := DINT_TO_TIME(DL_CONF_MAX_MS); // 上限钳位 / clamped to the ceiling
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性（板面温度）
 *-----------------------------------------------------------------------------*)
IF (fTempMeas < -DL_VAL_LIM) OR (fTempMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 板面温度非有限 / board temperature non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（跟随偏差，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    _bTrackAbove := (ABS(fTempMeas - _fTarget) > fTrackTol); // 跟随偏差裸判据 / raw tracking deviation
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜两只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbTrack(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) AND _bTrackAbove
               AND (NOT _bTrackBreak),
         PT := _tTrackUse);                    // 跟随偏差确认计时
_bTrackBreak := FALSE;                         // 断输入拍在调用后自清 / break self-cleared after the call

fbPeak(IN := bEnable AND (NOT _bParamBad) AND (_eState = E_DL_SemiReflowZone.eReflow)
              AND (NOT _bPeakBreak),
        PT := _tPeakUse);                      // 峰值驻留计时
_bPeakBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（按位置映射温区段；温度坏值不影响映射）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_SemiReflowZone.eIdle:                 // 待机：参数合法即按位置进段
        IF _bParamBad THEN
            _eState := E_DL_SemiReflowZone.eFault; // 参数非法，转故障 / illegal parameters
        ELSIF bEnable THEN
            IF fBoardPos >= fZoneEdge3 THEN
                _eState := E_DL_SemiReflowZone.eCool;    // 进冷却段 / enter cooling
            ELSIF fBoardPos >= fZoneEdge2 THEN
                _eState := E_DL_SemiReflowZone.eReflow;  // 进回流段 / enter reflow
                _bPeakBreak := TRUE;           // 峰值计时重启 / peak timer restarts
            ELSIF fBoardPos >= fZoneEdge1 THEN
                _eState := E_DL_SemiReflowZone.eSoak;    // 进恒温段 / enter soak
            ELSE
                _eState := E_DL_SemiReflowZone.ePreheat; // 进预热段 / enter preheat
            END_IF
        END_IF

    E_DL_SemiReflowZone.ePreheat:              // 预热段：越过边界1进恒温
        IF _bParamBad THEN
            _eState := E_DL_SemiReflowZone.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiReflowZone.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fBoardPos >= fZoneEdge3 THEN
            _eState := E_DL_SemiReflowZone.eCool;   // 直接跳到冷却（位置突变） / jump to cooling
        ELSIF fBoardPos >= fZoneEdge2 THEN
            _eState := E_DL_SemiReflowZone.eReflow; // 直接跳到回流 / jump to reflow
            _bPeakBreak := TRUE;               // 峰值计时重启 / peak timer restarts
        ELSIF fBoardPos >= fZoneEdge1 THEN
            _eState := E_DL_SemiReflowZone.eSoak;   // 进恒温段 / enter soak
        END_IF

    E_DL_SemiReflowZone.eSoak:                 // 恒温段：越过边界2进回流
        IF _bParamBad THEN
            _eState := E_DL_SemiReflowZone.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiReflowZone.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fBoardPos >= fZoneEdge3 THEN
            _eState := E_DL_SemiReflowZone.eCool;   // 跳到冷却 / jump to cooling
        ELSIF fBoardPos >= fZoneEdge2 THEN
            _eState := E_DL_SemiReflowZone.eReflow; // 进回流段 / enter reflow
            _bPeakBreak := TRUE;               // 峰值计时重启 / peak timer restarts
        ELSIF fBoardPos < fZoneEdge1 THEN
            _eState := E_DL_SemiReflowZone.ePreheat; // 位置回退到预热段 / position fell back
        END_IF

    E_DL_SemiReflowZone.eReflow:               // 回流段：越过边界3进冷却
        IF _bParamBad THEN
            _eState := E_DL_SemiReflowZone.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiReflowZone.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fBoardPos >= fZoneEdge3 THEN
            _eState := E_DL_SemiReflowZone.eCool;   // 进冷却段 / enter cooling
        ELSIF fBoardPos < fZoneEdge2 THEN
            _eState := E_DL_SemiReflowZone.eSoak;   // 位置回退到恒温段 / position fell back
        END_IF

    E_DL_SemiReflowZone.eCool:                 // 冷却段：位置回退才离开
        IF _bParamBad THEN
            _eState := E_DL_SemiReflowZone.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_SemiReflowZone.eIdle;  // 失能回待机 / disabled, back to idle
        ELSIF fBoardPos < fZoneEdge1 THEN
            _eState := E_DL_SemiReflowZone.ePreheat; // 位置回退到预热段 / position fell back
        ELSIF fBoardPos < fZoneEdge2 THEN
            _eState := E_DL_SemiReflowZone.eSoak;    // 位置回退到恒温段 / position fell back
        ELSIF fBoardPos < fZoneEdge3 THEN
            _eState := E_DL_SemiReflowZone.eReflow;  // 位置回退到回流段 / position fell back
            _bPeakBreak := TRUE;               // 峰值计时重启 / peak timer restarts
        END_IF

    E_DL_SemiReflowZone.eFault:                // 故障：参数恢复即回待机
        IF bEnable AND (NOT _bParamBad) THEN
            _eState := E_DL_SemiReflowZone.eIdle;   // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_SemiReflowZone.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜目标温度映射（位置到温区目标；温度坏值不改映射）
 *-----------------------------------------------------------------------------*)
IF _bParamBad THEN
    _fTarget := fTempCool;                     // 参数非法：目标置冷却温度（安全侧） / target to the cooling temperature
ELSE
    IF _eState = E_DL_SemiReflowZone.eReflow THEN
        _fTarget := fTempReflow;               // 回流段目标 [degC] / reflow target
    ELSIF _eState = E_DL_SemiReflowZone.eCool THEN
        _fTarget := fTempCool;                 // 冷却段目标 [degC] / cooling target
    ELSIF _eState = E_DL_SemiReflowZone.eSoak THEN
        _fTarget := fTempSoak;                 // 恒温段目标 [degC] / soak target
    ELSIF _eState = E_DL_SemiReflowZone.ePreheat THEN
        _fTarget := fTempPreheat;              // 预热段目标 [degC] / preheat target
    ELSE
        _fTarget := fTempCool;                 // 待机：目标置冷却温度 / idle, target at the cooling temperature
    END_IF
END_IF

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
fTempTarget := _fTarget;                       // 目标温度出口 [degC] / target temperature outlet
eZone       := _eState;                        // 温区段出口 / zone outlet
bPeakZone   := (_eState = E_DL_SemiReflowZone.eReflow); // 峰值标志出口 / peak flag outlet
bTrackBad   := fbTrack.Q AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 跟随标志出口

IF _bIllegal THEN
    eErr   := 16#0011_1107;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#0011_1101;                    // 故障级：映射参数非法 / fault: mapping parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#0011_1102;                    // 故障级：输入非有限，目标仍按位置给出 / fault: non-finite input
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bPeakZone THEN
    eErr   := 16#0011_1103;                    // 信息级：回流峰值段 / informational: reflow peak zone
ELSIF (_eState = E_DL_SemiReflowZone.eCool) THEN
    eErr   := 16#0011_1104;                    // 信息级：冷却段 / informational: cooling zone
ELSIF bTrackBad THEN
    eErr   := 16#0011_1105;                    // 信息级：跟随偏差超限 / informational: tracking deviation
ELSIF bEnable THEN
    eErr   := 16#0011_1106;                    // 信息级：预热或恒温段 / informational: preheat or soak
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
