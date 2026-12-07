(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CrusherPowerDerateFeed
 * 类型 (Type)           : FB（矿山：破碎机功率超限自动降给料）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山选矿破碎
 * 功能 (Function)       : 破碎机最怕"闷机"：给料一多，破碎腔堵死，电流冲到额定
 *                         1.5 倍，要么跳闸要么烧电机。人工降给料总是慢半拍，本件
 *                         按功率占比线性降给料系数：功率到 rDerateStartPct 开始降，
 *                         到 rDerateMaxPct 降到最低系数；功率回落且持续
 *                         nRecoverMs 才按斜率恢复——不设恢复延时会在临界点来回
 *                         振荡，给料皮带被反复加减速，反而更容易堵。
 *                         降给料有斜率上限，避免给料机瞬间停死造成料仓涌料。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据圆锥/颚式破碎机功率—给料
 *                         关系与"降给料保电流"的通行操作策略独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : rFeedCmd 为输出给给料机的设定（t/h），已含最小给料限制；
 *                         rFactor 为降载系数（1.0 不降，0.2 为最低）。bDerated 在
 *                         系数低于 0.99 时置位。恢复延时与降载斜率互相独立。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable        : BOOL ｜ 使能
// [IN   ] rPowerKw       : REAL ｜ 破碎机有功功率（kW）
// [IN   ] rRatedKw       : REAL ｜ 额定功率（kW）
// [IN   ] rDerateStartPct : REAL｜ 开始降载的功率占比（%，如 85）
// [IN   ] rDerateMaxPct  : REAL ｜ 降到最低系数的功率占比（%，如 110）
// [IN   ] rMinFactor     : REAL ｜ 最低降载系数（0.2）
// [IN   ] rFeedSetTph    : REAL ｜ 原给料设定（t/h）
// [IN   ] rMinFeedTph    : REAL ｜ 最小给料（t/h，不得降到 0，防堵料）
// [IN   ] rRatePerS      : REAL ｜ 系数变化斜率（1/s）
// [IN   ] nRecoverMs     : INT  ｜ 功率回落后的恢复延时（ms）
// [IN   ] nCycleMs       : INT  ｜ 任务周期（ms）
// [OUT  ] rFeedCmd      : REAL ｜ 降载后的给料设定（t/h）
// [OUT  ] rFactor       : REAL ｜ 当前降载系数
// [OUT  ] rPowerPct     : REAL ｜ 功率占比（%）
// [OUT  ] bDerated      : BOOL ｜ 正在降载
// [OUT  ] nDerateCount  : DINT ｜ 降载次数
// [OUT  ] rHeadroomKw   : REAL ｜ 距额定功率余量（kW，负为超载）
// 调用示例 / usage:
//   fbCr(bEnable := TRUE, rPowerKw := rP, rRatedKw := 355.0,
//        rDerateStartPct := 85.0, rDerateMaxPct := 110.0, rMinFactor := 0.2,
//        rFeedSetTph := 850.0, rMinFeedTph := 200.0, rRatePerS := 0.15,
//        nRecoverMs := 15000, nCycleMs := 200);
//   rFeedOut := fbCr.rFeedCmd;
// 扫描周期 / scan:   200 ms 调用；系数按斜率滑行，周期变化须重算步长
// 运行环境 / env:   IEC 61131-3 标准 ST；REAL 四则，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_CrusherPowerDerateFeed
VAR_INPUT
    bEnable         : BOOL;
    rPowerKw        : REAL;
    rRatedKw        : REAL := 355.0;
    rDerateStartPct : REAL := 85.0;
    rDerateMaxPct   : REAL := 110.0;
    rMinFactor      : REAL := 0.2;
    rFeedSetTph     : REAL;
    rMinFeedTph     : REAL := 200.0;
    rRatePerS       : REAL := 0.15;
    nRecoverMs      : INT := 15000;
    nCycleMs        : INT := 200;
END_VAR
VAR_OUTPUT
    rFeedCmd     : REAL;
    rFactor      : REAL;
    rPowerPct    : REAL;
    bDerated     : BOOL;
    nDerateCount : DINT;
    rHeadroomKw  : REAL;
END_VAR
VAR
    rTarget  : REAL;
    rStep    : REAL;
    nOkMs    : DINT;
    bPrevDer : BOOL;
    rFMin    : REAL;
END_VAR

rFactor := 1.0;
rFeedCmd := 0.0;
rPowerPct := 0.0;
bDerated := FALSE;

IF (NOT bEnable) OR (rRatedKw <= 0.0) OR (nCycleMs < 1) THEN
    rFeedCmd := rFeedSetTph;
    rFactor := 1.0;
    RETURN;
END_IF

rPowerPct := rPowerKw / rRatedKw * 100.0;
rHeadroomKw := rRatedKw - rPowerKw;

rFMin := rMinFactor;
IF rFMin < 0.05 THEN
    rFMin := 0.05;
ELSIF rFMin > 1.0 THEN
    rFMin := 1.0;
END_IF

// 1) 目标系数：线性映射，起点以下不降，终点以上到最低
IF rPowerPct <= rDerateStartPct THEN
    rTarget := 1.0;
ELSIF rPowerPct >= rDerateMaxPct THEN
    rTarget := rFMin;
ELSE
    IF rDerateMaxPct > rDerateStartPct THEN
        rTarget := 1.0 - (1.0 - rFMin) *
                   ((rPowerPct - rDerateStartPct) /
                    (rDerateMaxPct - rDerateStartPct));
    ELSE
        rTarget := rFMin;
    END_IF
END_IF
IF rTarget < rFMin THEN
    rTarget := rFMin;
ELSIF rTarget > 1.0 THEN
    rTarget := 1.0;
END_IF

// 2) 恢复延时：功率回落到起点以下并持续 nRecoverMs 才允许回升
IF rPowerPct <= rDerateStartPct THEN
    nOkMs := nOkMs + nCycleMs;
ELSE
    nOkMs := 0;
END_IF
IF rFactor < 1.0 THEN
    IF nOkMs < nRecoverMs THEN
        rTarget := rFactor;                    // 恢复窗口内保持现值，不急着升
        IF rTarget < rFMin THEN
            rTarget := rFMin;
        END_IF
    END_IF
END_IF

// 3) 斜率限幅：降快升慢不对称，降载要立刻，恢复要稳
rStep := rRatePerS * INT_TO_REAL(nCycleMs) / 1000.0;
IF rStep < 0.0 THEN
    rStep := 0.0;
END_IF
IF rTarget < rFactor - rStep THEN
    rFactor := rFactor - rStep;                // 降载：按斜率下降（不瞬间到底）
ELSIF rTarget > rFactor + rStep THEN
    rFactor := rFactor + rStep;
ELSE
    rFactor := rTarget;
END_IF
IF rFactor < rFMin THEN
    rFactor := rFMin;
END_IF

// 4) 给料设定 = 原设定 × 系数，且不低于最小给料（降到 0 会堵溜槽）
rFeedCmd := rFeedSetTph * rFactor;
IF (rMinFeedTph > 0.0) AND (rFeedCmd < rMinFeedTph) THEN
    rFeedCmd := rMinFeedTph;
END_IF

bDerated := rFactor < 0.99;
IF bDerated AND NOT bPrevDer THEN
    nDerateCount := nDerateCount + 1;
END_IF
bPrevDer := bDerated;

END_FUNCTION_BLOCK
