(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimPulseCountExpect
 * 类型 (Type)           : FB（有状态，计数窗口）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真·判定与激励
 * 功能 (Function)       :
 *   脉冲计数期望判定：在一个固定时长的观察窗内统计上升沿个数，与期望值比对，
 *   并区分"少了（丢步/丢脉冲）"与"多了（抖动/重复计数）"。
 *   ① 计数只认**上升沿**：把脉冲当电平统计会把一个持续高电平算成上千个脉冲；
 *   ② 窗口用调用方时标（tNow）推算，结束时自动开启下一窗，窗口起点不留残差——
 *      留残差会让每秒判定一次的场景长期漂移成"每 1.02 秒一次"；
 *   ③ 丢脉冲与多计数分别输出：多计数常是抖动或双边沿触发，丢脉冲常是扫描周期
 *      大于脉冲宽度（高频脉冲必须用硬件计数，本件用于低频工艺脉冲）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 边沿检测语义，
 *                         与 ISO 13849-1 中"脉冲丢失检测"用于运动/计量链监控的做法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；TIME 运算
 * 接口约定 (Contract)   : rWindowMs > 0；nTolPct ∈ 0..100；tNow 单调递增
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bPulse    : BOOL ｜ 被计数的脉冲信号
// [IN ] tNow      : TIME ｜ 当前时标
// [IN ] rWindowMs : REAL ｜ 观察窗时长（毫秒，>0）
// [IN ] nExpect   : INT   ｜ 窗口内期望脉冲数（≥0）
// [IN ] nTolPct   : INT   ｜ 允许偏差百分比 0..100（按期望值计）
// [OUT] nCount    : INT   ｜ 本窗已计脉冲
// [OUT] bVerdict  : BOOL ｜ 本窗判定（窗口结束的那一拍有效，保持到下一窗结束）
// [OUT] bWindowEnd: BOOL ｜ 本周期恰为窗口结束（单拍）
// [OUT] nLost     : INT   ｜ 本窗少计个数（期望−实测，负值归 0）
// [OUT] nExtra    : INT   ｜ 本窗多计个数（实测−期望，负值归 0）
// [OUT] rElapsedMs: REAL ｜ 本窗已过毫秒
// [OUT] bBad      : BOOL ｜ 入参非法（窗口时长≤0 / 容差越界）
// 计算口径 / formula: tol = round(expect*tolPct/100)；pass = |count-expect| ≤ tol
// 调用示例 / usage:
//   fbCnt(bPulse := bFlowPulse, tNow := tSimNow, rWindowMs := 1000.0,
//         nExpect := 50, nTolPct := 4);
//   IF fbCnt.bWindowEnd AND NOT fbCnt.bVerdict THEN bPulseFault := TRUE; END_IF;
// 扫描周期 / scan:  每周期调用；窗口按 tNow 差推进，与任务周期无关
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimPulseCountExpect
VAR_INPUT
    bPulse    : BOOL;
    tNow      : TIME;
    rWindowMs : REAL;
    nExpect   : INT;
    nTolPct   : INT;
END_VAR
VAR_OUTPUT
    nCount     : INT;
    bVerdict   : BOOL;
    bWindowEnd : BOOL;
    nLost      : INT;
    nExtra     : INT;
    rElapsedMs : REAL;
    bBad       : BOOL;
END_VAR
VAR
    bPulsePrev : BOOL;
    tWinStart  : TIME;
    rElapsed   : REAL;
    nTol       : INT;
    nDiff      : INT;
    bInited    : BOOL;   // 首周期对齐标记 / first-run flag
END_VAR

bBad := FALSE; bWindowEnd := FALSE;
rElapsed := 0.0;

// 段 1｜入参校验
IF rWindowMs <= 0.0 THEN
    bBad := TRUE;
    bVerdict := FALSE;
    RETURN;
END_IF;
IF (nTolPct < 0) OR (nTolPct > 100) OR (nExpect < 0) THEN
    bBad := TRUE;
    bVerdict := FALSE;
    RETURN;
END_IF;

// 段 2｜首周期对齐窗口起点（不在扫描中途起窗，避免首窗偏短误判）
IF NOT bInited THEN
    bInited := TRUE;
    tWinStart := tNow;
    nCount := 0;
    bVerdict := FALSE;
END_IF;

// 段 3｜上升沿计数
IF bPulse AND NOT bPulsePrev THEN
    nCount := nCount + 1;
END_IF;
bPulsePrev := bPulse;

// 段 4｜窗口推进：到点结算并立即起下一窗（起点取本拍时标，不结转残差）
rElapsed := TIME_TO_REAL(tNow - tWinStart) * 1000.0;

IF rElapsed >= rWindowMs THEN
    bWindowEnd := TRUE;
    nTol := (nExpect * nTolPct) / 100;
    nDiff := nCount - nExpect;
    IF nDiff < 0 THEN
        nLost := -nDiff;
        nExtra := 0;
    ELSE
        nLost := 0;
        nExtra := nDiff;
    END_IF;
    IF nDiff < 0 THEN
        nDiff := -nDiff;
    END_IF;
    bVerdict := (nDiff <= nTol);
    tWinStart := tNow;
    nCount := 0;
END_IF;

rElapsedMs := rElapsed;
END_FUNCTION_BLOCK
