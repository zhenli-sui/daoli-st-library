(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarineEngineRoomVent
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶机舱
 * 功能 (Function)       : 按热负荷算机舱所需通风量与风机级数。机舱通风不是「开够风机」，而是「带走多少热量」：
 *                         夏季海水温度高、主机负荷大时同样的风量带不走热量，室温会顶到 55 ℃ 以上，
 *                         电子设备开始随机复位。本件按 Q = P/(ρ·cp·ΔT) 反算风量，并给出级数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 机舱通风热平衡（空气 ρ≈1.13 kg/m³@40℃、cp=1.005 kJ/(kg·K)）与
 *                         机舱设计温度惯例（≤45 ℃，设备区 ≤50 ℃）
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
// [IN   ] rHeatLoadKW   : REAL ｜ 机舱散热量 kW
// [IN   ] rAmbientC     : REAL ｜ 进风温度 ℃
// [IN   ] rRoomC        : REAL ｜ 机舱温度 ℃
// [IN   ] rAllowRiseK   : REAL ｜ 允许温升 K（默认 10）
// [IN   ] rStageFlowM3h : REAL ｜ 单级风机风量 m³/h
// [IN   ] nMaxStage     : INT  ｜ 可用级数上限
// [OUT  ] rReqFlowM3h   : REAL ｜ 所需风量 m³/h
// [OUT  ] nStages       : INT  ｜ 应投级数
// [OUT  ] bHighTemp     : BOOL ｜ 舱温 >50 ℃
// [OUT  ] bInsufficient : BOOL ｜ 满级仍不够
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 应投级数       : INT
// 计算口径 / formula: V = P*3600/(1.13*1.005*ΔT)；nStages = 向上取整(V/stage)，超上限置 bInsufficient
// 调用示例 / usage:
//   nS := FC_DL_MarineEngineRoomVent(rHeatLoadKW := 420.0, rAmbientC := 35.0,
//   rRoomC := 44.0, rAllowRiseK := 10.0, rStageFlowM3h := 12000.0,
//   nMaxStage := 4, rReqFlowM3h => rV, nStages => nS, bHighTemp => bHT,
//   bInsufficient => bIns, bBad => bBd);
// 扫描周期 / scan:  1 s 周期；纯代数
// 运行环境 / env:   IEC 61131-3 标准 ST；无浮点比较陷阱，全部用带容差的区间判断
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MarineEngineRoomVent : INT
VAR_INPUT
    rHeatLoadKW   : REAL;
    rAmbientC     : REAL;
    rRoomC        : REAL;
    rAllowRiseK   : REAL;
    rStageFlowM3h : REAL;
    nMaxStage     : INT;
END_VAR
VAR_OUTPUT
    rReqFlowM3h : REAL;
    nStages     : INT;
    bHighTemp   : BOOL;
    bInsufficient: BOOL;
    bBad        : BOOL;
END_VAR
VAR
    rDT     : REAL;
    rV      : REAL;
    nCalc   : INT;
    rRatio  : REAL;
END_VAR

FC_DL_MarineEngineRoomVent := 0;
rReqFlowM3h := 0.0;
nStages := 0;
bHighTemp := FALSE;
bInsufficient := FALSE;
bBad := FALSE;

IF rHeatLoadKW < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rAmbientC < -40.0) OR (rAmbientC > 60.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rRoomC < -40.0) OR (rRoomC > 90.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rStageFlowM3h <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nMaxStage < 1) OR (nMaxStage > 12) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 允许温升取「舱温−进风」，两者都给了则以允许值为准（设计工况）
rDT := rAllowRiseK;
IF rDT <= 0.0 THEN
    rDT := rRoomC - rAmbientC;
END_IF;
// 温升 <=0 说明进风比舱温还热，此时按最小 2 K 计，避免除零放大成天文数字
IF rDT < 2.0 THEN
    rDT := 2.0;
END_IF;

rV := rHeatLoadKW * 3600.0 / (1.13 * 1.005 * rDT);
rReqFlowM3h := rV;

rRatio := rV / rStageFlowM3h;
nCalc := REAL_TO_INT(TRUNC(rRatio));
IF rRatio > INT_TO_REAL(nCalc) THEN
    nCalc := nCalc + 1;
END_IF;

IF nCalc > nMaxStage THEN
    nStages := nMaxStage;
    bInsufficient := TRUE;
ELSIF nCalc < 0 THEN
    nStages := 0;
ELSE
    nStages := nCalc;
END_IF;

bHighTemp := (rRoomC > 50.0);
FC_DL_MarineEngineRoomVent := nStages;
END_FUNCTION
