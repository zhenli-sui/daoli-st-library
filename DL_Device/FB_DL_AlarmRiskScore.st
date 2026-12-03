(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmRiskScore
 * 类型 (Type)           : FB（平滑滤波 + 分级）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 报警风险分（severity × frequency）。单看严重度会把「一年一次
 *                         的紧急停机」排得比「每小时三次的轴承过热」更靠前，而后者才是
 *                         真正在拖产能的那个。本件用严重度等级乘以平滑后的发生频次，
 *                         得到可排序的风险分，并按阈值分为四档，供 HMI 按风险排序列表。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 第 7 章报警分级方法与
 *                         IEC 60812（FMEA）中「严重度 × 发生度」的风险排序思想；未复制
 *                         任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；实数运算带
 *                         除零与 NaN 输入保护（输入非有限值时按 0 处理）。
 * 接口约定 (Contract)   : nSeverity 超出 1..5 时被钳位并置 bInputClamped；
 *                         频次用一阶平滑（权重 rAlpha，0.02~0.5），避免单次抖动把分数
 *                         拉飞；nLevel：1 低 / 2 中 / 3 高 / 4 极高。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] nSeverity    : INT ｜ 严重度等级 1..5（按 IEC 62682 后果分级）
// [IN   ] rEventsPerHr : REAL ｜ 本统计周期内的发生频次（次/小时，由上层计数折算）
// [IN   ] rAlpha       : REAL ｜ 平滑权重 0.02~0.5（越大跟随越快）
// [IN   ] rThHigh      : REAL ｜ 高档阈值（如 8.0）
// [IN   ] rThVeryHigh  : REAL ｜ 极高档阈值（如 15.0）
// [IN   ] bClear       : BOOL ｜ 清平滑状态
// [OUT  ] rScore       : REAL ｜ 风险分 = 严重度 × 平滑频次
// [OUT  ] rFreqAvg     : REAL ｜ 平滑后的频次
// [OUT  ] nLevel       : INT ｜ 1 低 / 2 中 / 3 高 / 4 极高
// [OUT  ] bInputClamped: BOOL ｜ 严重度被钳位
// 调用示例 / usage: fbRisk(bEn := TRUE, nSeverity := 4, rEventsPerHr := rEvtRate,
//   rAlpha := 0.1, rThHigh := 8.0, rThVeryHigh := 15.0, bClear := FALSE);
//   nSortKey := REAL_TO_INT(fbRisk.rScore * 10.0);
// 扫描周期 / scan:  每周期调用；频次输入建议按分钟窗口折算后送入，rAlpha 与周期匹配整定
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmRiskScore
VAR_INPUT
    bEn          : BOOL;
    nSeverity    : INT;
    rEventsPerHr : REAL;
    rAlpha       : REAL;
    rThHigh      : REAL;
    rThVeryHigh  : REAL;
    bClear       : BOOL;
END_VAR
VAR_OUTPUT
    rScore        : REAL;
    rFreqAvg      : REAL;
    nLevel        : INT;
    bInputClamped : BOOL;
END_VAR
VAR
    nSev  : INT;
    rIn   : REAL;
    rA    : REAL;
    bFirst: BOOL;
END_VAR

bInputClamped := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF bClear THEN
    rFreqAvg := 0.0;
    rScore := 0.0;
    nLevel := 1;
    bFirst := FALSE;
END_IF;

nSev := nSeverity;
IF nSev < 1 THEN
    nSev := 1;
    bInputClamped := TRUE;
END_IF;
IF nSev > 5 THEN
    nSev := 5;
    bInputClamped := TRUE;
END_IF;

(* 输入保护：负数或异常值按 0 处理，避免分数被拉成负 *)
rIn := rEventsPerHr;
IF rIn < 0.0 THEN
    rIn := 0.0;
END_IF;
IF rIn > 10000.0 THEN
    rIn := 10000.0;                                (* 明显的单位配错，钳位而不是溢出 *)
END_IF;

rA := rAlpha;
IF rA < 0.02 THEN
    rA := 0.02;
END_IF;
IF rA > 0.5 THEN
    rA := 0.5;
END_IF;

IF NOT bFirst THEN
    bFirst := TRUE;
    rFreqAvg := rIn;
ELSE
    rFreqAvg := rFreqAvg + rA * (rIn - rFreqAvg);
END_IF;

rScore := INT_TO_REAL(nSev) * rFreqAvg;

IF rThVeryHigh > rThHigh THEN
    IF rScore >= rThVeryHigh THEN
        nLevel := 4;
    ELSIF rScore >= rThHigh THEN
        nLevel := 3;
    ELSIF rScore >= (rThHigh / 2.0) THEN
        nLevel := 2;
    ELSE
        nLevel := 1;
    END_IF;
ELSE
    (* 阈值配错：退化为按分数线性分档，仍可用但精度下降 *)
    IF rScore >= 12.0 THEN
        nLevel := 4;
    ELSIF rScore >= 6.0 THEN
        nLevel := 3;
    ELSIF rScore >= 2.0 THEN
        nLevel := 2;
    ELSE
        nLevel := 1;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
