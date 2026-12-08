(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineSpontaneousCombIndex
 * 类型 (Type)           : FC（矿山：煤自燃标志气体指数判定）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山防灭火
 * 功能 (Function)       : 采空区浮煤自燃早期只表现为 CO 与 C2H4 的缓慢上升，
 *                         单看浓度绝对值不可靠（受风量、采样点影响）。本函数用
 *                         CO/ΔO2 比值（链烷比思路）与乙烯出现两条判据给出自燃
 *                         阶段：正常 / 缓慢氧化 / 加速氧化 / 明火，供束管监测
 *                         系统分级响应。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据煤自燃标志气体比值判据
 *                         （CO/ΔO2 与烯烃出现）独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : ΔO2 ≤ 0 时返回 -1（采样异常，不得判定）。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rCoPpm     : REAL ｜ CO 浓度（ppm）
// [IN ] rO2Pct     : REAL ｜ 采样点氧浓度（%）
// [IN ] rC2h4Ppm   : REAL ｜ 乙烯浓度（ppm）
// [IN ] rO2RefPct  : REAL ｜ 进风侧氧浓度（%，默认 20.9）
// [OUT] rCoDo2     : REAL ｜ CO/ΔO2 比值
// [OUT] nStage     : INT  ｜ 0 正常 / 1 缓慢氧化 / 2 加速氧化 / 3 明火征兆
// [OUT] bAlarm     : BOOL ｜ 需处置（≥2）
// 调用示例 / usage: rR := FC_DL_MineSpontaneousCombIndex(38.0, 19.4, 0.2, 20.9, nSt, bAl);
// 扫描周期 / scan:   随束管分析周期调用（通常 30 min 一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_MineSpontaneousCombIndex : REAL
VAR_INPUT
    rCoPpm    : REAL;
    rO2Pct    : REAL;
    rC2h4Ppm  : REAL;
    rO2RefPct : REAL := 20.9;
END_VAR
VAR_OUTPUT
    nStage : INT;
    bAlarm : BOOL;
END_VAR
VAR
    rDo2 : REAL;
END_VAR

nStage := 0;
bAlarm := FALSE;
rDo2 := rO2RefPct - rO2Pct;

IF rDo2 <= 0.0 THEN
    FC_DL_MineSpontaneousCombIndex := -1.0;
    RETURN;
END_IF

FC_DL_MineSpontaneousCombIndex := rCoPpm / rDo2;

// 分级：比值 >5 或出现乙烯即进入加速氧化，乙烯 >1 ppm 视为明火征兆
IF (FC_DL_MineSpontaneousCombIndex > 5.0) OR (rC2h4Ppm > 0.1) THEN
    nStage := 2;
ELSIF FC_DL_MineSpontaneousCombIndex > 2.0 THEN
    nStage := 1;
END_IF

IF rC2h4Ppm > 1.0 THEN
    nStage := 3;
END_IF

bAlarm := nStage >= 2;
END_FUNCTION
