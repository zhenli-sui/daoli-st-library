(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScreenBlindingIndex
 * 类型 (Type)           : FC（矿山：振动筛筛孔堵塞指数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山选矿筛分
 * 功能 (Function)       : 筛分效率下降有三种原因：给料过多、振幅不足、筛孔被堵。
 *                         前两者看电流与振幅就能分辨，第三种没有直接信号——只能靠
 *                         "振幅正常、给料正常，效率却掉了"来反推。本件只在振幅与
 *                         给料都处于正常带内时才计算堵塞指数，否则输出"不可判定"，
 *                         避免把"给料过多导致的效率下降"误报成堵孔（现场最常见的
 *                         误判，结果是白白停机清筛）。指数按效率相对基准的跌幅折算，
 *                         并给三级（关注/清洗/停机清理）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据振动筛筛孔堵塞（blinding）
 *                         的判别特征（振幅与给料正常而效率下降）与筛分效率定义
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 效率均为 0..100 的百分数。基准值应为"新筛网 + 额定工况"
 *                         下实测。bConclusive=FALSE 时 rIndex 无意义，不得用于决策。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rEffNow      : REAL ｜ 当前筛分效率（%）
// [IN   ] rEffBase     : REAL ｜ 基准效率（%，新筛网额定工况）
// [IN   ] rAmpNow      : REAL ｜ 当前振幅（mm，双振幅）
// [IN   ] rAmpBase     : REAL ｜ 基准振幅（mm）
// [IN   ] rFeedNow     : REAL ｜ 当前给料（t/h）
// [IN   ] rFeedBase    : REAL ｜ 额定给料（t/h）
// [IN   ] rAmpTolPct   : REAL ｜ 振幅允许偏离（%，如 12）
// [IN   ] rFeedTolPct  : REAL ｜ 给料允许偏离（%，如 15）
// [OUT  ] rIndex       : REAL ｜ 堵塞指数（0..100，越大越堵）
// [OUT  ] nLevel       : INT  ｜ 0 正常 / 1 关注 / 2 清洗 / 3 停机清理
// [OUT  ] bConclusive  : BOOL ｜ 判据成立（振幅与给料均在带内）
// [OUT  ] bAmpLow      : BOOL ｜ 振幅不足（效率下降另有原因）
// [OUT  ] bFeedHigh    : BOOL ｜ 给料过多（效率下降另有原因）
// 调用示例 / usage:
//   nLv := FC_DL_ScreenBlindingIndex(rEffNow := rEff, rEffBase := 92.0,
//       rAmpNow := rAmp, rAmpBase := 9.0, rFeedNow := rF, rFeedBase := 320.0,
//       rAmpTolPct := 12.0, rFeedTolPct := 15.0, rIndex => rIdx, nLevel => rLv,
//       bConclusive => bC, bAmpLow => bA, bFeedHigh => bFH);
// 扫描周期 / scan:   纯函数；建议 10 s 用平滑值调用，瞬时振幅波动大
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_ScreenBlindingIndex : INT
VAR_INPUT
    rEffNow     : REAL;
    rEffBase    : REAL := 90.0;
    rAmpNow     : REAL;
    rAmpBase    : REAL := 9.0;
    rFeedNow    : REAL;
    rFeedBase   : REAL;
    rAmpTolPct  : REAL := 12.0;
    rFeedTolPct : REAL := 15.0;
END_VAR
VAR_OUTPUT
    rIndex      : REAL;
    nLevel      : INT;
    bConclusive : BOOL;
    bAmpLow     : BOOL;
    bFeedHigh   : BOOL;
END_VAR
VAR
    rDrop : REAL;
    rAmpDev : REAL;
    rFeedDev : REAL;
END_VAR

FC_DL_ScreenBlindingIndex := 0;
rIndex := 0.0;
nLevel := 0;
bConclusive := FALSE;
bAmpLow := FALSE;
bFeedHigh := FALSE;

IF (rEffBase <= 0.0) OR (rAmpBase <= 0.0) OR (rFeedBase <= 0.0) THEN
    RETURN;
END_IF

// 1) 排除项：振幅不足与给料过多都会压低效率，必须先排除
rAmpDev := (rAmpNow - rAmpBase) / rAmpBase * 100.0;
rFeedDev := (rFeedNow - rFeedBase) / rFeedBase * 100.0;
bAmpLow := rAmpDev < (0.0 - ABS(rAmpTolPct));
bFeedHigh := rFeedDev > ABS(rFeedTolPct);

bConclusive := (NOT bAmpLow) AND (NOT bFeedHigh) AND (rAmpNow > 0.0);
IF NOT bConclusive THEN
    RETURN;                                    // 不可判定时不给指数，避免误导
END_IF

// 2) 堵塞指数 = 效率相对基准的跌幅（封顶 100）
rDrop := (rEffBase - rEffNow) / rEffBase * 100.0;
IF rDrop < 0.0 THEN
    rDrop := 0.0;
ELSIF rDrop > 100.0 THEN
    rDrop := 100.0;
END_IF
rIndex := rDrop;

// 3) 定级：跌幅 8% 关注、15% 清洗、25% 停机清理
IF rIndex >= 25.0 THEN
    nLevel := 3;
ELSIF rIndex >= 15.0 THEN
    nLevel := 2;
ELSIF rIndex >= 8.0 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF

FC_DL_ScreenBlindingIndex := nLevel;

END_FUNCTION
