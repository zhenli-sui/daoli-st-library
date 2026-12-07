(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PharmaAsepticDoseTrimLoop
 * 类型 (Type)           : FB（有状态，需单实例）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药·无菌灌装（装量闭环）
 * 功能 (Function)       :
 *   逐瓶称重反馈修正灌装行程：误差(µL) → 行程修正(mm)，输出限幅后的设定行程，并给出
 *   连续超差剔除判据。
 *   ① 修正必须"逐瓶小幅"：一步到位按误差反算会因称重滞后（瓶走到天平需数秒）产生
 *      振荡，本件按增益 + 单步限幅（默认 0.05 mm/瓶）消化滞后；
 *   ② 超差剔除用"连续 N 瓶"而不是"单瓶"：单瓶超差多为气泡或天平抖动，连续 3 瓶
 *      才说明系统偏移，这是避免误剔与漏剔的分界；
 *   ③ 停机（bRun=FALSE）时不累计、不修正，行程保持，恢复后从原设定续跑——不能清零，
 *      否则每次停机后前几瓶必然超差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EU GMP Annex 1（2022）
 *                         第 8.51 节（连续在线称重与偏差处理）、PDA TR26 第 6.2 节
 *                         （灌装泵校正策略）；连续剔除判据参考 GAMP 5 第 4.3 节
 *                         统计过程控制实践
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/INT
 * 接口约定 (Contract)   : 每瓶调一次（bNewVial 上升沿）；重量单位 mg，体积 µL
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bRun        : BOOL ｜ 线体运行；FALSE 时保持行程不修正
// [IN ] bNewVial    : BOOL ｜ 新瓶称重结果就绪（上升沿处理一次）
// [IN ] rWeightMg   : REAL ｜ 实测净重（mg）
// [IN ] rTargetMg   : REAL ｜ 目标净重（mg）
// [IN ] rTolPct     : REAL ｜ 装量公差（%）
// [IN ] rGainMmPerMg: REAL ｜ 增益（mm/mg），由泵排量反算，常规 1e-4 量级
// [IN ] rStepMaxMm  : REAL ｜ 单瓶最大修正（mm），默认 0.05
// [IN ] rStrokeInit : REAL ｜ 初始行程（mm）
// [IN ] rStrokeMin  : REAL ｜ 行程下限（mm）
// [IN ] rStrokeMax  : REAL ｜ 行程上限（mm）
// [OUT] rStrokeOut  : REAL ｜ 当前行程设定（mm）
// [OUT] rLastDevPct : REAL ｜ 上瓶相对偏差（%）
// [OUT] nConsecBad  : INT  ｜ 当前连续超差瓶数
// [OUT] bReject     : BOOL ｜ 本瓶应剔除（连续 3 瓶超差）
// [OUT] nRejectCnt  : INT  ｜ 累计剔除瓶数
// [OUT] bBad        : BOOL ｜ 入参非法
// 计算口径 / formula: dStroke = CLAMP(GAIN × (TGT − W), ±STEP_MAX)；连续 3 瓶超差即剔除
// 调用示例 / usage:
//   fbTrim(bRun := bLine, bNewVial := bWtOk, rWeightMg := rW,
//          rTargetMg := 20000.0, rTolPct := 3.0, rGainMmPerMg := 0.0001, rStepMaxMm := 0.05,
//          rStrokeInit := 6.4, rStrokeMin := 0.5, rStrokeMax := 20.0);
//   rStroke := fbTrim.rStrokeOut;
// 扫描周期 / scan:  主任务每扫描调用；上升沿判定新瓶，避免重复修正
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；无定时器依赖
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PharmaAsepticDoseTrimLoop
VAR_INPUT
    bRun         : BOOL;    // 运行 / Run
    bNewVial     : BOOL;    // 新瓶就绪 / New vial ready
    rWeightMg    : REAL;    // 实测净重 / Measured weight
    rTargetMg    : REAL;    // 目标净重 / Target weight
    rTolPct      : REAL;    // 公差 / Tolerance percent
    rGainMmPerMg : REAL;    // 增益 / Gain
    rStepMaxMm   : REAL;    // 单步上限 / Max step
    rStrokeInit  : REAL;    // 初始行程 / Initial stroke
    rStrokeMin   : REAL;    // 下限 / Lower limit
    rStrokeMax   : REAL;    // 上限 / Upper limit
END_VAR
VAR_OUTPUT
    rStrokeOut   : REAL;    // 行程设定 / Stroke setpoint
    rLastDevPct  : REAL;    // 上瓶偏差 / Last deviation
    nConsecBad   : INT;     // 连续超差 / Consecutive bad
    bReject      : BOOL;    // 剔除 / Reject this vial
    nRejectCnt   : INT;     // 累计剔除 / Reject count
    bBad         : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    bInit        : BOOL;    // 已初始化 / Initialised
    bPrev        : BOOL;    // 上周期 / Previous flag
    rStroke      : REAL;    // 内部行程 / Internal stroke
    rDev         : REAL;    // 偏差重量 / Weight error
    rDevPct      : REAL;    // 偏差百分比 / Deviation percent
    rStep        : REAL;    // 修正步长 / Correction step
    rTolMg       : REAL;    // 公差重量 / Tolerance in mg
END_VAR
VAR CONSTANT
    DL_BAD_LIMIT : INT  := 3;         // 连续超差阈 / Consecutive limit
    DL_STEP_ABS  : REAL := 0.05;     // 单步绝对上限 / Absolute step cap
END_VAR

// 段 1｜首次调用初始化行程（不依赖构造，FB 实例零初始化即可用）
IF NOT bInit THEN
    rStroke := rStrokeInit;
    bInit := TRUE;
END_IF;

bBad := FALSE;
bReject := FALSE;
rStrokeOut := rStroke;

// 段 2｜入参校验（每扫描都查，配方切换时可能瞬时非法）
IF (rTargetMg <= 0.0) OR (rTolPct <= 0.0) OR (rTolPct > 20.0)
   OR (rStrokeMin <= 0.0) OR (rStrokeMax <= rStrokeMin) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜停机：保持行程，不判定、不剔除
IF NOT bRun THEN
    bPrev := bNewVial;
    RETURN;
END_IF;

// 段 4｜新瓶上升沿处理一次
IF bNewVial AND NOT bPrev THEN
    bPrev := TRUE;
    rDev := rTargetMg - rWeightMg;
    rDevPct := rDev / rTargetMg * 100.0;
    rLastDevPct := rDevPct;
    rTolMg := rTargetMg * rTolPct / 100.0;

    // 段 4.1｜连续超差计数
    IF (rWeightMg < (rTargetMg - rTolMg)) OR (rWeightMg > (rTargetMg + rTolMg)) THEN
        nConsecBad := nConsecBad + 1;
    ELSE
        nConsecBad := 0;
    END_IF;
    IF nConsecBad >= DL_BAD_LIMIT THEN
        bReject := TRUE;
        nRejectCnt := nRejectCnt + 1;
    END_IF;

    // 段 4.2｜行程修正：增益×误差，再按单步上限夹取（吸收称重滞后）
    rStep := rGainMmPerMg * rDev;
    IF rStep > rStepMaxMm THEN
        rStep := rStepMaxMm;
    ELSIF rStep < -rStepMaxMm THEN
        rStep := -rStepMaxMm;
    END_IF;
    IF rStep > DL_STEP_ABS THEN
        rStep := DL_STEP_ABS;
    ELSIF rStep < -DL_STEP_ABS THEN
        rStep := -DL_STEP_ABS;
    END_IF;
    rStroke := rStroke + rStep;

    // 段 4.3｜行程限幅：越界即夹住，不让泵走进机械死区
    IF rStroke > rStrokeMax THEN
        rStroke := rStrokeMax;
    ELSIF rStroke < rStrokeMin THEN
        rStroke := rStrokeMin;
    END_IF;

    rStrokeOut := rStroke;
ELSIF NOT bNewVial THEN
    bPrev := FALSE;
END_IF;
END_FUNCTION_BLOCK
