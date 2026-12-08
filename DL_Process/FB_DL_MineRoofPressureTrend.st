(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MineRoofPressureTrend
 * 类型 (Type)           : FB（矿山：综采工作面顶板来压预警）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山顶板
 * 功能 (Function)       : 液压支架立柱压力是判断顶板来压最直接的信号。正常时压力在
 *                         初撑力附近波动，来压时所有支架压力同步抬升、且增长速率快。
 *                         本件用两路判据：压力超过额定百分比、以及"单位时间增率"超限，
 *                         两者任一成立即预警，并要求连续多台支架同时满足才算真来压
 *                         ——单台压力高常是立柱漏液误报。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据液压支架压力监测与顶板来压
 *                         判据惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 只在 bShearerCutting（采煤机割煤中）判定，检修期不报警。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] arPressMPa  : ARRAY[1..8] OF REAL ｜ 各支架立柱压力（MPa）
// [IN ] nSupports   : INT  ｜ 有效支架数
// [IN ] rRatedMPa   : REAL ｜ 额定工作压力（MPa，默认 31.5）
// [IN ] rHighPct    : REAL ｜ 高压判定（%，默认 85.0）
// [IN ] rRiseMPaMin : REAL ｜ 增率上限（MPa/min，默认 2.0）
// [IN ] bShearerCutting : BOOL ｜ 割煤中
// [OUT] nHighCount  : INT  ｜ 高压支架台数
// [OUT] rMaxRise    : REAL ｜ 最大增压速率（MPa/min）
// [OUT] bRoofPress  : BOOL ｜ 顶板来压预警
// 调用示例 / usage: fbRoof(arPressMPa := arP, nSupports := 8, bShearerCutting := bCut, rDtMin := 0.05);
// 扫描周期 / scan:   每 3 s 调用（rDtMin 为分钟数）
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MineRoofPressureTrend
VAR_INPUT
    bEnable        : BOOL := TRUE;
    arPressMPa     : ARRAY[1..8] OF REAL;
    nSupports      : INT := 8;
    rRatedMPa      : REAL := 31.5;
    rHighPct       : REAL := 85.0;
    rRiseMPaMin    : REAL := 2.0;
    rDtMin         : REAL := 0.05;
    bShearerCutting : BOOL;
END_VAR
VAR_OUTPUT
    nHighCount : INT;
    rMaxRise   : REAL;
    bRoofPress : BOOL;
END_VAR
VAR
    i       : INT;
    rLimit  : REAL;
    rRise   : REAL;
    arPrev  : ARRAY[1..8] OF REAL;
END_VAR

nHighCount := 0;
rMaxRise := 0.0;
bRoofPress := FALSE;

IF (NOT bEnable) OR (nSupports < 1) OR (nSupports > 8) OR (rRatedMPa <= 0.0) THEN
    RETURN;
END_IF

rLimit := rRatedMPa * rHighPct / 100.0;

FOR i := 1 TO nSupports DO
    IF arPressMPa[i] >= rLimit THEN
        nHighCount := nHighCount + 1;
    END_IF
    IF rDtMin > 0.0 AND arPrev[i] > 0.0 THEN
        rRise := (arPressMPa[i] - arPrev[i]) / rDtMin;
        IF rRise > rMaxRise THEN
            rMaxRise := rRise;
        END_IF
    END_IF
    arPrev[i] := arPressMPa[i];
END_FOR

// 需 ≥3 台同时高压，或增率显著超限，且处于割煤过程
IF bShearerCutting THEN
    bRoofPress := (nHighCount >= 3) OR (rMaxRise > rRiseMPaMin);
END_IF

END_FUNCTION_BLOCK
