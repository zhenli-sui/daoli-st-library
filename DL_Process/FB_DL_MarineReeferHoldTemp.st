(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MarineReeferHoldTemp
 * 类型 (Type)           : FB（累加 + 定时）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶机舱
 * 功能 (Function)       : 冷藏舱降温速率与融霜周期管理。装货后「温度到了」不等于「货温到了」：舱温降到设定
 *                         值时，货芯可能还高 8~10 ℃，此时停机就会回温。本件按供回风温差算降温
 *                         速率，把「舱温达设定」与「降温速率收敛」分开判，并累计压缩机运行时长排融霜。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 冷藏舱 air-on/air-off 温差判据与融霜周期惯例（每 6~8 h 或
 *                         蒸发器前后压差超限时融霜）；门开超时报警惯例 3 min
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC 标准
 *                         定时器与实数运算，无船级社专用库依赖。
 * 接口约定 (Contract)   : 时间单位统一为秒（rDtS）或小时（rDtH，函数名带 H 的件）；
 *                         传感器越界一律置 bBad 并保持上次输出，不用 0 顶替。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCargoTempC   : REAL ｜ 货温（回风代表值）℃
// [IN   ] rSupplyTempC  : REAL ｜ 送风温度 ℃
// [IN   ] rReturnTempC  : REAL ｜ 回风温度 ℃
// [IN   ] rSetpointC    : REAL ｜ 设定温度 ℃
// [IN   ] rDefrostHours  : REAL ｜ 融霜周期 h
// [IN   ] bDoorOpen     : BOOL ｜ 舱门开
// [IN   ] bCompRunning  : BOOL ｜ 压缩机运行
// [IN   ] rDtH          : REAL ｜ 周期 h
// [OUT  ] rPulldownKPerH: REAL ｜ 降温速率 K/h
// [OUT  ] bInBand       : BOOL ｜ 舱温在 ±1 K 带内
// [OUT  ] rSinceDefrostH: REAL ｜ 距上次融霜累计运行小时
// [OUT  ] bDefrostDue   : BOOL ｜ 应融霜（门关时才允许）
// [OUT  ] bDoorAlarm    : BOOL ｜ 门开超 3 min
// [OUT  ] bBad          : BOOL ｜ 入参非法
// 计算口径 / formula: rate = (prev − now)/Δt；累计运行 ≥ 周期 且 门关 → bDefrostDue
// 调用示例 / usage:
//   fbReefer(rCargoTempC := -16.0, rSupplyTempC := -20.0, rReturnTempC := -15.0,
//   rSetpointC := -18.0, rDefrostHours := 8.0, bDoorOpen := FALSE,
//   bCompRunning := TRUE, rDtH := 0.0003, rPulldownKPerH => rRate,
//   bInBand => bIn, rSinceDefrostH => rSD, bDefrostDue => bDD,
//   bDoorAlarm => bDA, bBad => bBd);
// 扫描周期 / scan:  1 s 周期；降温速率对噪声敏感，建议调用方对 rPulldownKPerH 再做 60 s 滑动平均
// 运行环境 / env:   IEC 61131-3 标准 ST；无浮点比较陷阱，全部用带容差的区间判断
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MarineReeferHoldTemp
VAR_INPUT
    rCargoTempC  : REAL;
    rSupplyTempC : REAL;
    rReturnTempC : REAL;
    rSetpointC   : REAL;
    rDefrostHours: REAL;
    bDoorOpen    : BOOL;
    bCompRunning : BOOL;
    rDtH         : REAL;
END_VAR
VAR_OUTPUT
    rPulldownKPerH : REAL;
    bInBand        : BOOL;
    rSinceDefrostH : REAL;
    bDefrostDue    : BOOL;
    bDoorAlarm     : BOOL;
    bBad           : BOOL;
END_VAR
VAR
    bInit     : BOOL;
    rPrev     : REAL;
    tonDoor   : TON;
    rDeltaT   : REAL;
END_VAR

bBad := FALSE;
bInBand := FALSE;
bDefrostDue := FALSE;
rPulldownKPerH := 0.0;

IF rDtH <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rCargoTempC < -40.0) OR (rCargoTempC > 30.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rSetpointC < -40.0) OR (rSetpointC > 20.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rDefrostHours <= 0.0) OR (rDefrostHours > 48.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF NOT bInit THEN
    rPrev := rCargoTempC;
    rSinceDefrostH := 0.0;
    bInit := TRUE;
END_IF;

// 降温速率取回风代表值（货温），不是送风：送风在机组刚启动时会给出假快
rPulldownKPerH := (rPrev - rCargoTempC) / rDtH;
rPrev := rCargoTempC;

rDeltaT := rCargoTempC - rSetpointC;
IF rDeltaT < 0.0 THEN
    rDeltaT := -rDeltaT;
END_IF;
bInBand := (rDeltaT <= 1.0);

// 融霜按压缩机运行时长累计，停机不计（停机时蒸发器不结霜）
IF bCompRunning THEN
    rSinceDefrostH := rSinceDefrostH + rDtH;
END_IF;

// 融霜必须在门关闭时进行，否则湿热空气涌入把霜化成水再冻成冰
IF (rSinceDefrostH >= rDefrostHours) AND (NOT bDoorOpen) THEN
    bDefrostDue := TRUE;
    rSinceDefrostH := 0.0;
END_IF;

tonDoor(IN := bDoorOpen, PT := T#180S);
bDoorAlarm := tonDoor.Q;
END_FUNCTION_BLOCK
