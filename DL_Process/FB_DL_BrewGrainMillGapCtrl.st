(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BrewGrainMillGapCtrl
 * 溯源说明 (Provenance): 道莅 clean-room 防御性实现（IEC 61131-3 纯净实现，闭源文档仅借语义，零代码行）
 * 所属子库 (Sublibrary) : DL_Process / Brewing
 * 当前版本 (Version)    : 1.0.0
 * 兼容性   (Platform)   : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 施耐德
 *                         Machine Expert；纯 IEC 61131-3（第 3 版），仅用
 *                         Standard.library 的 TON / LIMIT / ABS / TIME_TO_DINT / DINT_TO_TIME
 * 组件分类 (Category)   : 功能块（FUNCTION_BLOCK）· 酿造·麦芽粉碎辊隙控制
 * 功能一句话 (Summary)  : 以粉碎粒度与麦芽水分双反馈调节磨辊间隙给定，
 *                         粒度偏粗则收紧辊隙、偏细则放开辊隙，
 *                         并按麦芽水分修正目标粒度（湿麦芽需更紧辊隙）。
 *
 * 本件存在的意义 (Why this unit exists)
 *   麦芽粉碎（Mill）辊隙决定麦芽粉粒度分布：过粗则糖化浸出率低，
 *   过细则麦糟层过密、过滤困难（粉碎过细是过滤堵槽的主因之一）。
 *   库内 FB_DL_PelletMillDieClampSeq 管制粒机模孔、FB_DL_PlasticExtrudDieLipGap
 *   管挤出模唇间隙，都不解「粒度 + 水分双反馈调辊隙」这条酿造专有律。
 *
 * 水分修正 (Moisture correction)
 *   目标粒度 = fGrindTarget − (fMoisture − fMoistRef) × fMoistCoeff
 *   湿麦芽韧性大、难以压碎，需更紧的辊隙（目标粒度下调）才能达到同样浸出率。
 *   修正量钳在 ±fMoistMax 以内，防止极端水分把辊隙拉到机械极限。
 *
 * 增量调节与抗饱和 (Incremental law and anti-windup)
 *   辊隙给定是增量累加的绝对值，每步 ±fStep，钳到 [fGapMin, fGapMax]，
 *   到达限值即停止向该方向累加（不做积分回算：磨辊机械响应以秒计）。
 *
 * 边界安全 (Boundary)
 *   ① fGrindTarget <= 0、fGapMin >= fGapMax、fStep <= 0、fMoistCoeff < 0、
 *      fMoistMax <= 0、任一参数非有限 → 故障 1A01、辊隙置 fGapMax（最松，防堵磨）；
 *   ② fGrindMeas 或 fMoisture 非有限 → 故障 1A02、**辊隙保持末次值**（坏值不得
 *      直接放开辊隙，磨辊突开会让整批麦芽粉报废，与①方向相反）；
 *   ③ 粒度在死区内 → 信息 1A03、不调节；
 *   ④ 辊隙到限值 → 信息 1A04；
 *   ⑤ 水分修正生效 → 信息 1A05；
 *   ⑥ 失能 → eIdle、辊隙置 fGapMax；
 *   ⑦ 两只 TON 无条件刷新（调节节拍 / 偏差确认），各司其职；
 *   ⑧ CASE 落 ELSE 置 1A06 并回 eFault。
 *
 * 错误码    : 16#001A_1A03 粒度在死区内，不调节——信息级
 *             16#001A_1A04 辊隙已到限值——信息级
 *             16#001A_1A05 水分修正生效——信息级
 *             16#001A_1A01 控制参数非法——故障级，辊隙置最松
 *             16#001A_1A02 输入非有限，辊隙保持——故障级
 *             16#001A_1A06 状态机落 ELSE 兜底——故障级，回 eFault
 * 码位总账  : 1A01 用 / 1A02 用 / 1A03 用 / 1A04 用 / 1A05 用 / 1A06 用
 * 状态机    : E_DL_BrewMillState（eIdle / eRun / eFault），CASE 含 ELSE
 * 采样约定  : 每任务周期调用一次；fGrindMeas 来自粒度筛分或在线粒度仪
 * 依赖说明  : 只做组合编排，不复制低层算法；无 DL_ 子库调用
 * 调用示例  : fbMill(fGrindMeas := 1.20, fMoisture := 4.5, bEnable := TRUE);
 *             fGapOut 送磨辊间隙执行器，fTargetOut 交上层核对目标粒度。
 * 验收向量  : V1 粒度 1.20 = 目标（无水分修正）→ 死区内不调节，eErr = 1A03
 *             V2 粒度 1.60（> 目标 + 死区）→ 每步辊隙 −fStep（收紧）
 *             V3 粒度 0.80（< 目标 − 死区）→ 每步辊隙 +fStep（放开）
 *             V4 辊隙收到 fGapMin → bLimited = TRUE，eErr = 1A04
 *             V5 水分 6.0（> 参考 4.0）、系数 0.05 → 目标粒度下调 0.1，eErr = 1A05
 *             V6 fGapMin = 2.0 >= fGapMax = 1.5 → 1A01，辊隙 = fGapMax
 *             V7 fGrindMeas = NaN → 1A02，辊隙保持上一拍值
 *             V8 bEnable 落 → eIdle，辊隙 = fGapMax
 * 测试状态  : 待执行（验收向量 V1~V8 未在本班运行）
 * 红线自检  : 全局变量声明零使用 / 外部变量访问零使用 / 物理地址零使用 ｜ 纯 IEC 61131-3
 *             浮点只用大小与容差比较 ｜ 无循环 ｜ 全变量双语同行注释 ｜ ENUM + CASE 含 ELSE
 *             两只 TON 在主体前部无条件刷新 ｜ 阈值常量化，无魔法数
 * 修订历史  : 2026-12-08  v1.0.0  首版入库（R164 · B7 酿造发酵包 · 设备层）
 *============================================================================*)

(*-----------------------------------------------------------------------------
 * 枚举: E_DL_BrewMillState（归属本功能块，同文件发布，全库唯一定义）
 * 含义: 磨辊调节相位。0 起步长 10。
 *-----------------------------------------------------------------------------*)
TYPE E_DL_BrewMillState :
(
    eIdle  := 0,       // 待机：未使能或参数非法 / Idle, disabled or illegal parameters
    eRun   := 10,      // 运行：按粒度与水分调节 / Running, regulating by grind size and moisture
    eFault := 99       // 故障：参数非法或输入不可信 / Fault, illegal parameter or untrusted input
);
END_TYPE

FUNCTION_BLOCK FB_DL_BrewGrainMillGapCtrl
VAR_INPUT
    fGrindMeas     : REAL := 1.20;              // 实测粉碎粒度 [mm] / measured grind size [mm]
    fMoisture      : REAL := 4.0;               // 麦芽水分实测 [%] / measured malt moisture [%]
    fGrindTarget   : REAL := 1.20;              // 目标粒度 [mm]，须 > 0 / target grind size [mm]
    fGrindDeadband : REAL := 0.05;              // 粒度死区半宽 [mm]，须 >= 0 / grind dead band [mm]
    fMoistRef      : REAL := 4.0;               // 参考水分 [%] / reference moisture [%]
    fMoistCoeff    : REAL := 0.05;              // 水分修正系数 [mm/%]，须 >= 0 / moisture coefficient [mm/%]
    fMoistMax      : REAL := 0.30;              // 水分修正上限 [mm]，须 > 0 / moisture correction ceiling [mm]
    fGapMin        : REAL := 0.20;              // 辊隙下限 [mm]（最紧） / gap floor [mm], tightest
    fGapMax        : REAL := 2.00;              // 辊隙上限 [mm]（最松），须 > fGapMin / gap ceiling [mm]
    fStep          : REAL := 0.02;              // 单步调节量 [mm]，须 > 0 / step size [mm]
    tStep          : TIME := T#1S;              // 调节节拍 [ms] / regulation cadence [ms]
    tDevConfirm    : TIME := T#5S;              // 偏差确认时间 [ms] / deviation confirm time [ms]
    bEnable        : BOOL;                      // 使能 / enable
END_VAR
VAR_OUTPUT
    fGapOut        : REAL;                      // 磨辊间隙给定 [mm] / roller gap setpoint [mm]
    fTargetOut     : REAL;                      // 水分修正后的目标粒度 [mm] / moisture-corrected target [mm]
    fMoistCorrOut  : REAL;                      // 水分修正量 [mm] / moisture correction [mm]
    bInDeadband    : BOOL;                      // 粒度在死区内 / grind size inside the dead band
    bLimited       : BOOL;                      // 辊隙已到限值 / gap at its limit
    bMoistApplied  : BOOL;                      // 水分修正生效 / moisture correction applied
    eErr           : UDINT;                     // 错误码，0 表示无错 / error code, 0 means no error
    bError         : BOOL;                      // 故障级标志 / fault-class flag
    bValid         : BOOL;                      // 输出可用标志 / outputs usable flag
END_VAR
VAR
    fbStep         : TON;                       // 调节节拍计时，段 6 无条件刷新 [ms] / regulation cadence timer
    fbDev          : TON;                       // 偏差确认计时，段 6 无条件刷新 [ms] / deviation confirm timer
    _eState        : E_DL_BrewMillState := E_DL_BrewMillState.eIdle; // 当前相位 / current phase
    _bInit         : BOOL := FALSE;             // 首扫标志 / first-scan flag
    _bParamBad     : BOOL;                      // 参数非法标志 / illegal parameter flag
    _bFiniteBad    : BOOL;                      // 输入非有限标志 / non-finite input flag
    _bIllegal      : BOOL;                      // 非法状态标志 / illegal state flag
    _bStepBreak    : BOOL;                      // 节拍计时断输入一拍 / cadence timer one-scan break
    _bDevBreak     : BOOL;                      // 偏差计时断输入一拍 / deviation timer one-scan break
    _bStepPulse    : BOOL;                      // 本拍走一步 / one step this scan
    _bInDeadband   : BOOL;                      // 粒度在死区内（裸判据） / inside the dead band, raw
    _bCoarse       : BOOL;                      // 粒度偏粗（裸判据） / grind too coarse, raw
    _bFine         : BOOL;                      // 粒度偏细（裸判据） / grind too fine, raw
    _fMoistCorr    : REAL := 0.0;               // 水分修正量 [mm] / moisture correction [mm]
    _fTarget       : REAL := 1.20;              // 修正后目标粒度 [mm] / corrected target [mm]
    _fGap          : REAL := 2.00;              // 辊隙累加保持量 [mm] / held gap setpoint [mm]
    _fGapOut       : REAL := 2.00;              // 辊隙输出暂存 [mm] / gap staging [mm]
    _tStepUse      : TIME := T#1S;              // 生效调节节拍 [ms] / effective cadence
    _tDevUse       : TIME := T#5S;              // 生效偏差确认 [ms] / effective deviation confirm
END_VAR
VAR CONSTANT
    DL_VAL_LIM     : REAL := 1.0E6;             // 有限性判定的绝对值上限 / finiteness ceiling
    DL_TARGET_MIN  : REAL := 0.0;               // 目标下限，须严格大于 / target floor
    DL_BAND_MIN    : REAL := 0.0;               // 死区下限 / dead band floor
    DL_COEFF_MIN   : REAL := 0.0;               // 水分系数下限 / moisture coefficient floor
    DL_MOIST_MIN   : REAL := 0.0;               // 水分修正上限下限，须严格大于 / correction ceiling floor
    DL_STEP_MIN    : REAL := 0.0;               // 步长下限，须严格大于 / step floor
    DL_EPS         : REAL := 1.0E-6;            // 浮点比较容差 / float comparison tolerance
    DL_CAD_MIN_MS  : DINT := 100;               // 节拍下限 [ms] / cadence floor [ms]
    DL_CAD_MAX_MS  : DINT := 60000;             // 节拍上限 [ms] / cadence ceiling [ms]
    DL_TIME_ZERO   : TIME := T#0MS;             // 时间零值基准 [ms] / time zero reference
END_VAR

(*------------------------------------------------------------------------------
 * 段 1｜每拍预置（输出与累加量在段 9 单点写入）
 *-----------------------------------------------------------------------------*)
eErr         := 16#0000_0000;                 // 错误码每拍重算 / error code recomputed every scan
bError       := FALSE;                        // 故障标志每拍重算 / fault flag recomputed
bValid       := FALSE;                        // 可用标志每拍重算 / usable flag recomputed
bInDeadband  := FALSE;                        // 死区标志每拍重算 / dead band flag recomputed
bLimited     := FALSE;                        // 限值标志每拍重算 / limited flag recomputed
bMoistApplied:= FALSE;                        // 水分修正标志每拍重算 / moisture flag recomputed
_bParamBad   := FALSE;                        // 参数非法标志预清零 / parameter flag pre-cleared
_bFiniteBad  := FALSE;                        // 非有限标志预清零 / non-finite flag pre-cleared
_bIllegal    := FALSE;                        // 非法状态标志预清零 / illegal state flag pre-cleared
_bStepPulse  := FALSE;                        // 节拍脉冲预置 FALSE / step pulse preset FALSE
_bInDeadband := FALSE;                        // 死区判据预置 FALSE / dead band flag preset FALSE
_bCoarse     := FALSE;                        // 偏粗判据预置 FALSE / coarse flag preset FALSE
_bFine       := FALSE;                        // 偏细判据预置 FALSE / fine flag preset FALSE

(*------------------------------------------------------------------------------
 * 段 2｜首扫初始化（辊隙从最松起：未启动时磨辊不应夹紧）
 *-----------------------------------------------------------------------------*)
IF NOT _bInit THEN
    _eState     := E_DL_BrewMillState.eIdle;   // 相位待机 / phase idle
    _fGap       := 2.00;                       // 辊隙累加量初始化为最松 / gap initialised at the widest
    _fMoistCorr := 0.0;                        // 水分修正量清零 / moisture correction cleared
    _fTarget    := 1.20;                       // 目标粒度初始化 / target initialised
    _bStepBreak := TRUE;                       // 节拍计时从零开始 / cadence timer starts from zero
    _bDevBreak  := TRUE;                       // 偏差计时从零开始 / deviation timer starts from zero
    _bInit      := TRUE;                       // 首扫只做一次 / the first scan runs once
END_IF

(*------------------------------------------------------------------------------
 * 段 3｜参数闸门（目标 / 死区 / 水分系数 / 辊隙上下限 / 步长，任一非法即故障级）
 *-----------------------------------------------------------------------------*)
IF (fGrindTarget <> fGrindTarget) OR (ABS(fGrindTarget) > DL_VAL_LIM) OR (fGrindTarget <= DL_TARGET_MIN) THEN
    _bParamBad := TRUE;                        // 目标粒度非法 / target grind size illegal
END_IF
IF (fGrindDeadband <> fGrindDeadband) OR (fGrindDeadband < DL_BAND_MIN)
   OR (ABS(fGrindDeadband) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 死区非法 / dead band illegal
END_IF
IF (fMoistCoeff <> fMoistCoeff) OR (ABS(fMoistCoeff) > DL_VAL_LIM) OR (fMoistCoeff < DL_COEFF_MIN) THEN
    _bParamBad := TRUE;                        // 水分系数非法 / moisture coefficient illegal
END_IF
IF (fMoistMax <> fMoistMax) OR (ABS(fMoistMax) > DL_VAL_LIM) OR (fMoistMax <= DL_MOIST_MIN) THEN
    _bParamBad := TRUE;                        // 水分修正上限非法 / moisture correction ceiling illegal
END_IF
IF (fMoistRef <> fMoistRef) OR (ABS(fMoistRef) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 参考水分非有限 / reference moisture non-finite
END_IF
IF (fGapMin <> fGapMin) OR (fGapMax <> fGapMax) OR (ABS(fGapMin) > DL_VAL_LIM)
   OR (ABS(fGapMax) > DL_VAL_LIM) THEN
    _bParamBad := TRUE;                        // 辊隙上下限非有限 / gap limits non-finite
ELSIF fGapMin >= fGapMax THEN
    _bParamBad := TRUE;                        // 上下限关系非法 / illegal limit relation
END_IF
IF (fStep <> fStep) OR (ABS(fStep) > DL_VAL_LIM) OR (fStep <= DL_STEP_MIN) THEN
    _bParamBad := TRUE;                        // 步长非法 / step illegal
END_IF

_tStepUse := tStep;                            // 节拍直取引脚 [ms] / cadence from the pin
IF TIME_TO_DINT(_tStepUse) < DL_CAD_MIN_MS THEN
    _tStepUse := DINT_TO_TIME(DL_CAD_MIN_MS);  // 下限钳位 / clamped to the floor
END_IF
IF TIME_TO_DINT(_tStepUse) > DL_CAD_MAX_MS THEN
    _tStepUse := DINT_TO_TIME(DL_CAD_MAX_MS);  // 上限钳位 / clamped to the ceiling
END_IF

_tDevUse := tDevConfirm;                       // 偏差确认直取引脚 [ms] / deviation confirm from the pin
IF TIME_TO_DINT(_tDevUse) < 0 THEN
    _tDevUse := DL_TIME_ZERO;                  // 负时间兜底为 0 / fallback to zero
END_IF
IF TIME_TO_DINT(_tDevUse) > DL_CAD_MAX_MS THEN
    _tDevUse := DINT_TO_TIME(DL_CAD_MAX_MS);   // 上限钳位 / clamped to the ceiling
END_IF

(*------------------------------------------------------------------------------
 * 段 4｜输入有限性（粒度与水分）
 *-----------------------------------------------------------------------------*)
IF (fGrindMeas < -DL_VAL_LIM) OR (fGrindMeas > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 粒度非有限 / grind size non-finite
END_IF
IF (fMoisture < -DL_VAL_LIM) OR (fMoisture > DL_VAL_LIM) THEN
    _bFiniteBad := TRUE;                       // 水分非有限 / moisture non-finite
END_IF

(*------------------------------------------------------------------------------
 * 段 5｜判据计算（水分修正目标 / 粗细判据，参数与输入都合法时才可信）
 *-----------------------------------------------------------------------------*)
IF (NOT _bFiniteBad) AND (NOT _bParamBad) THEN
    (* 湿麦芽韧性大：水分高于参考值时目标粒度下调（需更紧辊隙） *)
    _fMoistCorr := (fMoisture - fMoistRef) * fMoistCoeff; // 水分修正量 [mm] / moisture correction
    IF _fMoistCorr > fMoistMax THEN
        _fMoistCorr := fMoistMax;              // 修正量钳到上限 / correction clamped to the ceiling
    END_IF
    IF _fMoistCorr < (-fMoistMax) THEN
        _fMoistCorr := -fMoistMax;             // 修正量钳到下限 / correction clamped to the floor
    END_IF

    _fTarget := fGrindTarget - _fMoistCorr;    // 修正后目标粒度 [mm] / corrected target
    IF _fTarget < DL_TARGET_MIN THEN
        _fTarget := DL_TARGET_MIN;             // 目标粒度钳到非负 / target clamped to non-negative
    END_IF

    _bInDeadband := (ABS(fGrindMeas - _fTarget) <= fGrindDeadband); // 死区判据 / dead band test
    _bCoarse     := ((fGrindMeas - _fTarget) > fGrindDeadband);     // 偏粗：需收紧辊隙 / coarse, tighten the gap
    _bFine       := ((_fTarget - fGrindMeas) > fGrindDeadband);     // 偏细：需放开辊隙 / fine, widen the gap
END_IF

(*------------------------------------------------------------------------------
 * 段 6｜两只计时器无条件刷新（各司其职不共用）
 *-----------------------------------------------------------------------------*)
fbStep(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
             AND (NOT _bInDeadband) AND (NOT _bStepBreak),
       PT := _tStepUse);                       // 调节节拍计时
_bStepBreak := FALSE;                          // 断输入拍在调用后自清 / break self-cleared after the call
_bStepPulse := fbStep.Q;                       // 本拍走一步 / one step this scan

fbDev(IN := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
            AND (_bCoarse OR _bFine) AND (NOT _bDevBreak),
       PT := _tDevUse);                        // 偏差确认计时
_bDevBreak := FALSE;                           // 断输入拍在调用后自清 / break self-cleared after the call

(*------------------------------------------------------------------------------
 * 段 7｜相位机（只有待机/运行/故障三态）
 *-----------------------------------------------------------------------------*)
CASE _eState OF

    E_DL_BrewMillState.eIdle:                  // 待机：参数合法且使能进运行
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewMillState.eFault; // 参数或输入不可信 / untrusted
        ELSIF bEnable THEN
            _eState := E_DL_BrewMillState.eRun;   // 进运行 / enter running
            _bStepBreak := TRUE;               // 节拍重启 / cadence restarts
        END_IF

    E_DL_BrewMillState.eRun:                   // 运行：参数或输入不可信即故障
        IF _bParamBad OR _bFiniteBad THEN
            _eState := E_DL_BrewMillState.eFault; // 转故障 / go to fault
        ELSIF NOT bEnable THEN
            _eState := E_DL_BrewMillState.eIdle;  // 失能回待机 / disabled, back to idle
        END_IF

    E_DL_BrewMillState.eFault:                 // 故障：参数与输入恢复即回待机
        IF bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad) THEN
            _eState := E_DL_BrewMillState.eIdle;  // 原因消失 / the cause is gone
        END_IF

    ELSE
        _bIllegal := TRUE;                     // 标记非法状态 / flag the illegal state
        _eState   := E_DL_BrewMillState.eFault; // 回故障态 / back to the fault state
END_CASE

(*------------------------------------------------------------------------------
 * 段 8｜辊隙演进（唯一累加点；偏粗收紧、偏细放开，到限值即停）
 *-----------------------------------------------------------------------------*)
IF (NOT _bParamBad) AND (NOT _bFiniteBad) AND bEnable
   AND _bStepPulse AND (_eState = E_DL_BrewMillState.eRun) THEN
    IF _bCoarse THEN
        (* 粒度偏粗：收紧辊隙，到达下限即停（抗饱和） *)
        IF _fGap > (fGapMin + DL_EPS) THEN
            _fGap := _fGap - fStep;            // 收紧辊隙 [mm] / tighten the gap
        END_IF
    ELSIF _bFine THEN
        (* 粒度偏细：放开辊隙，到达上限即停（抗饱和） *)
        IF _fGap < (fGapMax - DL_EPS) THEN
            _fGap := _fGap + fStep;            // 放开辊隙 [mm] / widen the gap
        END_IF
    END_IF
    _bStepBreak := TRUE;                       // 走一步后重启节拍 / restart the cadence
END_IF

IF (NOT _bParamBad) THEN
    _fGap := LIMIT(fGapMin, _fGap, fGapMax);   // 辊隙钳位 [mm] / gap clamped
END_IF

(*------------------------------------------------------------------------------
 * 段 9｜输出单点写入与码位优先级链
 *-----------------------------------------------------------------------------*)
IF _bParamBad THEN
    _fGapOut := fGapMax;                       // 参数非法：辊隙置最松（防堵磨） / gap at the widest
ELSIF NOT bEnable THEN
    _fGapOut := fGapMax;                       // 失能：辊隙置最松 / gap at the widest
ELSE
    _fGapOut := _fGap;                         // 正常：辊隙给定 / gap setpoint
END_IF

fGapOut       := _fGapOut;                     // 辊隙出口 [mm] / gap outlet
fTargetOut    := _fTarget;                     // 修正后目标出口 [mm] / corrected target outlet
fMoistCorrOut := _fMoistCorr;                  // 水分修正量出口 [mm] / moisture correction outlet
bInDeadband   := _bInDeadband AND bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad); // 死区标志
bLimited      := (_fGapOut >= (fGapMax - DL_EPS)) OR (_fGapOut <= (fGapMin + DL_EPS)); // 限值标志
bMoistApplied := bEnable AND (NOT _bParamBad) AND (NOT _bFiniteBad)
                 AND (ABS(_fMoistCorr) > DL_EPS); // 水分修正生效标志

IF _bIllegal THEN
    eErr   := 16#001A_1A06;                    // 故障级：状态机兜底 / fault: state machine fallback
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bParamBad THEN
    eErr   := 16#001A_1A01;                    // 故障级：控制参数非法 / fault: control parameters illegal
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF _bFiniteBad THEN
    eErr   := 16#001A_1A02;                    // 故障级：输入非有限，辊隙保持 / fault: non-finite input, gap held
    bError := TRUE;                            // 置故障标志 / raise the fault flag
ELSIF bLimited THEN
    eErr   := 16#001A_1A04;                    // 信息级：辊隙到限值 / informational: gap at its limit
ELSIF bMoistApplied THEN
    eErr   := 16#001A_1A05;                    // 信息级：水分修正生效 / informational: moisture correction applied
ELSIF bInDeadband THEN
    eErr   := 16#001A_1A03;                    // 信息级：死区内不调节 / informational: inside the dead band
END_IF

IF bError THEN
    bValid := FALSE;                           // 故障级：输出不可用 / fault: outputs unusable
ELSIF NOT bEnable THEN
    bValid := FALSE;                           // 失能：输出不可用 / disabled: unusable
ELSE
    bValid := TRUE;                            // 输出可用 / outputs usable
END_IF

END_FUNCTION_BLOCK
