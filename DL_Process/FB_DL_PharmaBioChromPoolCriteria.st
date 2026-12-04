(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PharmaBioChromPoolCriteria
 * 类型 (Type)           : FB（有状态，收集池起止锁存）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·生物制药上游（层析）
 * 功能 (Function)       :
 *   按 UV 吸收曲线自动判定收集池起止：起收用"上一循环学习到的峰高 × 起收%"
 *   作门限，停止用"本循环起收后跟踪到的峰高 × 停止%"作门限，两者都按沿判定并锁存。
 *   ① **起收不能用本循环峰值做门限**：UV 正在上升时当前值恒等于"本循环峰值"，
 *      拿它的 10% 当门限，任何非零 UV 都会立即满足——池子从进样就开始收。
 *      故起收门限取上一循环的峰高（rPrevPeak），首次运行无此值时不下判断，
 *      置 bNeedTeach 提示先跑一针学习；
 *   ② 停止门限用"起收后"的峰值（只增不减），这样峰顶过了才开始按比例收尾；
 *   ③ 起/止都做沿判定并锁存，避免跨阈值抖动重复置位，把一池拆成十几池。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Cytiva《Protein Purification
 *                         Handbook》第 6 章 UV 峰收集（% of peak 收集）做法；
 *                         门限取上一循环峰高属现场"学习型"参数化，理由见上①
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 0 < rStopPct < rStartPct ≤ 100；rPrevPeak=0 表示未学习
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bRun      : BOOL ｜ 本循环运行中（FALSE 时冻结状态）
// [IN ] bReset    : BOOL ｜ 清状态（换柱/换批必须清）
// [IN ] rUv       : REAL ｜ 当前 UV 吸收（mAU）
// [IN ] rPrevPeak : REAL ｜ 上一循环峰高（0 = 尚未学习，本件不自动起收）
// [IN ] rStartPct : REAL ｜ 起收阈值 = 上循环峰高 × 该百分比（如 10.0）
// [IN ] rStopPct  : REAL ｜ 停止阈值 = 本循环峰高 × 该百分比（如 5.0）
// [OUT] bCollecting: BOOL ｜ 正在收集
// [OUT] bDone     : BOOL ｜ 本循环收集已结束（锁存）
// [OUT] bStarted  : BOOL ｜ 本循环已起收过
// [OUT] bNeedTeach: BOOL ｜ 未学习到峰高，需先跑一针或人工给门限
// [OUT] rPeak     : REAL ｜ 本循环已见峰值（只增不减）
// [OUT] rStartTh  : REAL ｜ 当前起收门限
// [OUT] rStopTh   : REAL ｜ 当前停止门限
// [OUT] bBad      : BOOL ｜ 入参非法
// 计算口径 / formula: startTh=rPrevPeak*start%；stopTh=rPeak*stop%；沿判定 + 锁存
// 调用示例 / usage:
//   fbPool(bRun := bChromRun, bReset := bNewCycle, rUv := rUv280,
//          rPrevPeak := rLastRunPeak, rStartPct := 10.0, rStopPct := 5.0);
//   IF fbPool.bCollecting THEN fbValvePool(bOpen := TRUE); END_IF;
// 扫描周期 / scan:  每周期调用；UV 采样通常 1~5 Hz，沿判定不受采样率影响
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PharmaBioChromPoolCriteria
VAR_INPUT
    bRun      : BOOL;
    bReset    : BOOL;
    rUv       : REAL;
    rPrevPeak : REAL;
    rStartPct : REAL;
    rStopPct  : REAL;
END_VAR
VAR_OUTPUT
    bCollecting : BOOL;
    bDone       : BOOL;
    bStarted    : BOOL;
    bNeedTeach  : BOOL;
    rPeak       : REAL;
    rStartTh    : REAL;
    rStopTh     : REAL;
    bBad        : BOOL;
END_VAR
VAR
    bUvAboveStart : BOOL;
    bUvBelowStop  : BOOL;
END_VAR

bBad := FALSE;

// 段 1｜入参校验（阈值关系反了会"一起收就停"）
IF (rStartPct <= 0.0) OR (rStartPct > 100.0) THEN
    bBad := TRUE; bCollecting := FALSE; RETURN;
END_IF;
IF (rStopPct <= 0.0) OR (rStopPct >= rStartPct) THEN
    bBad := TRUE; bCollecting := FALSE; RETURN;
END_IF;
IF (rUv < 0.0) OR (rPrevPeak < 0.0) THEN
    bBad := TRUE; bCollecting := FALSE; RETURN;
END_IF;

// 段 2｜复位
IF bReset THEN
    bCollecting := FALSE;
    bDone := FALSE;
    bStarted := FALSE;
    rPeak := 0.0;
    rStartTh := 0.0;
    rStopTh := 0.0;
    bUvAboveStart := FALSE;
    bUvBelowStop := FALSE;
    RETURN;
END_IF;

// 段 3｜门限：起收用上循环峰高（避免"当前值=峰值"的自证），停止用本循环峰高
rStartTh := rPrevPeak * rStartPct / 100.0;
bNeedTeach := (rPrevPeak <= 0.0) AND (NOT bStarted);

// 段 4｜本循环峰值跟踪（只增不减；起收后继续跟踪，供停止门限用）
IF (bRun AND bStarted) AND (rUv > rPeak) THEN
    rPeak := rUv;
END_IF;
rStopTh := rPeak * rStopPct / 100.0;

// 段 5｜状态机
IF bRun THEN
    // 起收：UV 上穿起收门限（沿判定），且必须有学习值
    IF (NOT bStarted) AND (NOT bUvAboveStart) AND (rPrevPeak > 0.0) AND (rUv >= rStartTh) THEN
        bStarted := TRUE;
        bCollecting := TRUE;
        rPeak := rUv;                 // 起收点作为峰值初值（其后只增）
        bUvAboveStart := TRUE;
    END_IF;
    IF rStartTh > 0.0 THEN
        IF rUv < rStartTh THEN
            bUvAboveStart := FALSE;
        END_IF;
    END_IF;

    // 停止：起收后 UV 下穿停止门限（沿判定），一次锁存即结束
    IF bCollecting THEN
        IF (NOT bUvBelowStop) AND (rStopTh > 0.0) AND (rUv <= rStopTh) THEN
            bCollecting := FALSE;
            bDone := TRUE;
            bUvBelowStop := TRUE;
        END_IF;
        IF rUv > rStopTh THEN
            bUvBelowStop := FALSE;
        END_IF;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
