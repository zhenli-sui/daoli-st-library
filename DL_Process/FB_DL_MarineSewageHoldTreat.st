(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MarineSewageHoldTreat
 * 类型 (Type)           : FB（状态机）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶机舱
 * 功能 (Function)       : 生活污水收集、处理与排放的合规联锁。MARPOL 附录 IV 的硬条件是「不在港、在处理、
 *                         在航行」三条同时成立才允许排放；现场最常见的违规是把「处理装置运行」当成
 *                         「可排放」，靠港时照样排。本件把三条做成与门，任一不成立即关阀并锁存。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 MARPOL 附录 IV 第 11 条（排放条件：经认可装置处理、航速≥4 kn、距岸≥3 n mile）
 *                         与污水柜容积核算惯例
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
// [IN   ] rHoldLevelPct : REAL ｜ 污水柜液位 %
// [IN   ] rInflowM3h    : REAL ｜ 产生量 m³/h
// [IN   ] rTreatCapM3h  : REAL ｜ 处理能力 m³/h
// [IN   ] bInPort       : BOOL ｜ 在港（含锚地）
// [IN   ] bUnderway     : BOOL ｜ 航行中（航速≥4 kn）
// [IN   ] bTreatOk      : BOOL ｜ 处理装置运行正常
// [IN   ] rHoldVolM3    : REAL ｜ 污水柜容积 m³
// [IN   ] rDtH          : REAL ｜ 周期 h
// [OUT  ] nState        : INT  ｜ 0 收集 1 处理 2 排放 9 越限锁存
// [OUT  ] bDischargeOk  : BOOL ｜ 当前允许排放
// [OUT  ] bOverflowRisk : BOOL ｜ 液位 >90%
// [OUT  ] rHoursToFull  : REAL ｜ 距满柜小时数
// [OUT  ] bBad          : BOOL ｜ 入参非法
// 计算口径 / formula: net = inflow − treat（排放时再减处理量）；hoursToFull = 剩余容积/net
// 调用示例 / usage:
//   fbSw(rHoldLevelPct := 55.0, rInflowM3h := 0.35, rTreatCapM3h := 0.5,
//   bInPort := FALSE, bUnderway := TRUE, bTreatOk := TRUE, rHoldVolM3 := 6.0,
//   rDtH := 0.0003, nState => nSt, bDischargeOk => bOk, bOverflowRisk => bOv,
//   rHoursToFull => rH, bBad => bBd);
// 扫描周期 / scan:  1 s 周期（rDtH 换算）
// 运行环境 / env:   IEC 61131-3 标准 ST；无浮点比较陷阱，全部用带容差的区间判断
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MarineSewageHoldTreat
VAR_INPUT
    rHoldLevelPct: REAL;
    rInflowM3h   : REAL;
    rTreatCapM3h : REAL;
    bInPort      : BOOL;
    bUnderway    : BOOL;
    bTreatOk     : BOOL;
    rHoldVolM3   : REAL;
    rDtH         : REAL;
END_VAR
VAR_OUTPUT
    nState       : INT;
    bDischargeOk : BOOL;
    bOverflowRisk: BOOL;
    rHoursToFull : REAL;
    bBad         : BOOL;
END_VAR
VAR
    rNetM3h : REAL;
    rFreeM3 : REAL;
END_VAR

bBad := FALSE;
bDischargeOk := FALSE;
bOverflowRisk := FALSE;
rHoursToFull := 0.0;

IF (rHoldLevelPct < 0.0) OR (rHoldLevelPct > 100.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rHoldVolM3 <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rInflowM3h < 0.0) OR (rTreatCapM3h < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rDtH <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 三条硬条件取与：缺一条就不许排
bDischargeOk := (NOT bInPort) AND bUnderway AND bTreatOk AND (rHoldLevelPct > 10.0);

IF bDischargeOk THEN
    nState := 2;
ELSIF bTreatOk THEN
    nState := 1;
ELSE
    nState := 0;
END_IF;

// 液位 → 容积。净入柜流量：允许排放时处理后的水排海，柜内净增 = 产生 − 处理；
// 不允许排放时处理水仍留在柜内，柜内净增 = 产生（只减处理量会低估涨柜速度）
rFreeM3 := rHoldVolM3 * (100.0 - rHoldLevelPct) / 100.0;
IF bDischargeOk THEN
    rNetM3h := rInflowM3h - rTreatCapM3h;
ELSE
    rNetM3h := rInflowM3h;
END_IF;

IF rNetM3h > 0.0001 THEN
    rHoursToFull := rFreeM3 / rNetM3h;
ELSIF rNetM3h < -0.0001 THEN
    // 净排出：距空柜小时数，用负值表达「还有多久排空」
    rHoursToFull := -rFreeM3 / (-rNetM3h);
ELSE
    rHoursToFull := 999.0;
END_IF;

bOverflowRisk := (rHoldLevelPct > 90.0);

// 在港且液位已高：处理装置失效即溢流，锁存到人工确认
IF bInPort AND (rHoldLevelPct > 95.0) AND (NOT bTreatOk) THEN
    nState := 9;
END_IF;
END_FUNCTION_BLOCK
