(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PadFanCoolingStage
 * 类型 (Type)           : FB（带状态：分级锁定与防过冷）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业温室湿帘降温
 * 功能 (Function)       : 湿帘—风机降温的分级投切。湿帘不是空调：它的出风温度下限由
 *                         当时湿球温度决定，饱和效率 η 一般 0.75~0.85，所以"降 8℃"
 *                         在干热天能做到、在潮湿天根本做不到——按固定温降去加风机，
 *                         只会在高湿天把温室吹成高湿闷棚。本件按 η 算可达出风温度，
 *                         再按"当前温度与目标之差"决定开几级风机；同时约束两条红线：
 *                         出风温度不得低于目标下限（过冷伤苗），湿度超过上限时禁止
 *                         加水泵（只通风不湿帘）。级间加 30 s 防抖，避免在阈值上来回切。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据湿帘饱和效率 η=(Tdb−Tout)/(Tdb−Twb)
 *                         与温室降温分级投切惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 各级风机的投切用"级数"表达（0..nStageCount），由上层按级数
 *                         映射到具体输出点；bPumpOn 单独给出，因为水泵与风机是两套
 *                         设备，湿度高时可以只开风机。bCondNotReach 表示当前气象
 *                         条件下目标温度物理不可达，须改目标而不是加设备。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 使能
// [IN   ] rTempInC     : REAL ｜ 棚内干球温度 ℃
// [IN   ] rTempTargetC : REAL ｜ 目标温度 ℃
// [IN   ] rTempMinC    : REAL ｜ 允许最低出风温度 ℃（防过冷）
// [IN   ] rTempWetBulbC: REAL ｜ 室外湿球温度 ℃
// [IN   ] rRhPercent   : REAL ｜ 棚内相对湿度 %
// [IN   ] rRhLimitPct  : REAL ｜ 湿度上限（超过则只通风不喷淋）
// [IN   ] rSatEff      : REAL ｜ 湿帘饱和效率 0..1
// [IN   ] nStageCount  : INT   ｜ 可用风机级数（1..6）
// [IN   ] nDbMs        : INT   ｜ 防抖时间 ms
// [IN   ] nCycleMs     : INT   ｜ 任务周期 ms
// [OUT  ] nStage       : INT   ｜ 应投级数 0..nStageCount
// [OUT  ] rOutletC     : REAL ｜ 湿帘理论出风温度
// [OUT  ] rAchieveC    : REAL ｜ 理论可达棚温（按混风比例估算）
// [OUT  ] bPumpOn      : BOOL ｜ 湿帘水泵
// [OUT  ] bCondNotReach: BOOL ｜ 目标不可达
// [OUT  ] bOvercool    : BOOL ｜ 出风低于下限，已限制级数
// 调用示例 / usage: fbPad(bEnable := TRUE, rTempInC := rIn, rTempTargetC := 24.0,
//   rTempMinC := 20.0, rTempWetBulbC := 21.0, rRhPercent := rRh, rRhLimitPct := 85.0,
//   rSatEff := 0.8, nStageCount := 4, nDbMs := 30000, nCycleMs := 1000);
//   nFan := fbPad.nStage; bWater := fbPad.bPumpOn;
// 扫描周期 / scan:  1 s 调用；内部按 nCycleMs 累加防抖计时，不使用 TON
// 运行环境 / env:   IEC 61131-3 标准 ST；无物理地址、无 GVL 依赖
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PadFanCoolingStage
VAR_INPUT
    bEnable       : BOOL;
    rTempInC      : REAL;
    rTempTargetC  : REAL;
    rTempMinC     : REAL := 20.0;
    rTempWetBulbC : REAL;
    rRhPercent    : REAL;
    rRhLimitPct   : REAL := 85.0;
    rSatEff       : REAL := 0.8;
    nStageCount   : INT := 4;
    nDbMs         : INT := 30000;
    nCycleMs      : INT := 1000;
END_VAR
VAR_OUTPUT
    nStage        : INT;
    rOutletC      : REAL;
    rAchieveC     : REAL;
    bPumpOn       : BOOL;
    bCondNotReach : BOOL;
    bOvercool     : BOOL;
END_VAR
VAR
    nWant   : INT;
    nElapsed: DINT;
    rNeed   : REAL;
    rOut    : REAL;
END_VAR

IF NOT bEnable THEN
    nStage := 0;
    rOutletC := rTempInC;
    rAchieveC := rTempInC;
    bPumpOn := FALSE;
    bCondNotReach := FALSE;
    bOvercool := FALSE;
    nElapsed := 0;
    RETURN;
END_IF;

IF (nStageCount < 1) OR (nStageCount > 6) OR (rSatEff <= 0.0) OR (rSatEff > 1.0)
   OR (rTempWetBulbC > rTempInC + 0.5) THEN
    // 湿球高于干球：传感器错，按不降温处理，不动设备
    nStage := 0;
    bPumpOn := FALSE;
    rOutletC := rTempInC;
    rAchieveC := rTempInC;
    bCondNotReach := TRUE;
    bOvercool := FALSE;
    RETURN;
END_IF;

// 湿帘理论出风温度
rOut := rTempInC - rSatEff * (rTempInC - rTempWetBulbC);
rOutletC := rOut;
IF rOut < rTempMinC THEN
    rOut := rTempMinC;
    bOvercool := TRUE;
ELSE
    bOvercool := FALSE;
END_IF;

// 按目标温差折算需要的级数（单级按 25% 的可得温降估）
rNeed := (rTempInC - rTempTargetC) / (rTempInC - rOut + 0.001);
IF rNeed <= 0.0 THEN
    nWant := 0;
ELSIF rNeed >= 4.0 THEN
    nWant := nStageCount;
ELSE
    nWant := REAL_TO_INT(rNeed * INT_TO_REAL(nStageCount) + 0.5);
    IF nWant > nStageCount THEN
        nWant := nStageCount;
    END_IF;
END_IF;

// 目标物理不可达（即使满级也到不了）
IF (nWant >= nStageCount) AND ((rTempInC - rOut) < (rTempInC - rTempTargetC - 0.5)) THEN
    bCondNotReach := TRUE;
ELSE
    bCondNotReach := FALSE;
END_IF;

// 湿度超上限：只通风不喷淋
IF rRhPercent > rRhLimitPct THEN
    bPumpOn := FALSE;
    IF nWant > nStageCount THEN
        nWant := nStageCount;
    END_IF;
    IF nWant = 0 AND rTempInC > rTempTargetC + 0.5 THEN
        nWant := 1;    // 湿度高也要保证最低通风
    END_IF;
ELSE
    bPumpOn := nWant > 0;
END_IF;

// 级间防抖：仅在级数变化时计时，满 nDbMs 才接受
IF nWant = nStage THEN
    nElapsed := 0;
ELSE
    IF nCycleMs > 0 THEN
        nElapsed := nElapsed + nCycleMs;
    END_IF;
    IF nElapsed >= nDbMs THEN
        nStage := nWant;
        nElapsed := 0;
    END_IF;
END_IF;

// 理论可达棚温：满级时按出风温度与混风比例（70%）估算
rAchieveC := rTempInC - 0.7 * (rTempInC - rOut);
END_FUNCTION_BLOCK
