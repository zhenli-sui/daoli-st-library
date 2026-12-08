(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MineHoistRopeTensionDiff
 * 类型 (Type)           : FB（矿山：多绳提升钢丝绳张力差监视）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山提升
 * 功能 (Function)       : 多绳摩擦提升有 4~6 根钢丝绳共同承载，张力不均会让个别绳
 *                         提前疲劳断裂。规范要求各绳张力与平均值之差不超过 ±10%。
 *                         本件对最多 6 根绳逐根算张力、均值、最大偏差，超限即报警，
 *                         并抑制"空载静止"下的误报（静止时张力本就不均）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据多绳摩擦提升张力平衡要求独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 有效绳数 <2 直接返回，不判定。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] arTensionKN : ARRAY[1..6] OF REAL ｜ 各绳张力（kN）
// [IN ] nRopeCount  : INT  ｜ 有效绳数（2~6）
// [IN ] bRunning    : BOOL ｜ 提升机运行中（静止不判）
// [IN ] rTolPct     : REAL ｜ 允许偏差（%，默认 10.0）
// [OUT] rAvgKN      : REAL ｜ 平均张力（kN）
// [OUT] rMaxDevPct  : REAL ｜ 最大偏差（%）
// [OUT] nWorstRope  : INT  ｜ 偏差最大的绳号
// [OUT] bUnbalance  : BOOL ｜ 张力不均
// 调用示例 / usage: fbRope(arTensionKN := arT, nRopeCount := 4, bRunning := bRun);
// 扫描周期 / scan:   每 100 ms 调用（提升机动态过程快）
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MineHoistRopeTensionDiff
VAR_INPUT
    bEnable    : BOOL := TRUE;
    arTensionKN : ARRAY[1..6] OF REAL;
    nRopeCount : INT := 4;
    bRunning   : BOOL;
    rTolPct    : REAL := 10.0;
END_VAR
VAR_OUTPUT
    rAvgKN     : REAL;
    rMaxDevPct : REAL;
    nWorstRope : INT;
    bUnbalance : BOOL;
END_VAR
VAR
    i      : INT;
    rSum   : REAL;
    rDev   : REAL;
    rAbsDev : REAL;
END_VAR

rAvgKN := 0.0;
rMaxDevPct := 0.0;
nWorstRope := 0;
bUnbalance := FALSE;

IF (NOT bEnable) OR (nRopeCount < 2) OR (nRopeCount > 6) THEN
    RETURN;
END_IF

FOR i := 1 TO nRopeCount DO
    rSum := rSum + arTensionKN[i];
END_FOR

rAvgKN := rSum / INT_TO_REAL(nRopeCount);
IF rAvgKN <= 0.0 THEN
    RETURN;
END_IF

FOR i := 1 TO nRopeCount DO
    rDev := (arTensionKN[i] - rAvgKN) / rAvgKN * 100.0;
    rAbsDev := ABS(rDev);
    IF rAbsDev > rMaxDevPct THEN
        rMaxDevPct := rAbsDev;
        nWorstRope := i;
    END_IF
END_FOR

// 静止时张力不均属正常（罐笼停位不水平），只在运行中判定
IF bRunning THEN
    bUnbalance := rMaxDevPct > rTolPct;
END_IF

END_FUNCTION_BLOCK
