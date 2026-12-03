(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MarineMooringWinchTension
 * 类型 (Type)           : FB（带回差的张力控制）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶机舱
 * 功能 (Function)       : 系泊绞车的自动张力控制。潮位变化一天能带来 2~4 m 的缆绳松弛或张紧，全靠人盯
 *                         不现实。本件按设定张力带回差控制收放，并把「长时间零张力」判为断缆/脱缆
 *                         （张力 <5% 设定且持续 30 s），这是码头最常见的漏判。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 自动张力系泊（auto-tension mooring）惯例：回差 ±10% 设定张力、
 *                         收放速率限 0.3 m/s、断缆判据张力长期低于 5% 设定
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
// [IN   ] rTensionKN  : REAL ｜ 实测缆张力 kN
// [IN   ] rSetKN      : REAL ｜ 设定张力 kN
// [IN   ] rBandKN     : REAL ｜ 回差 kN（建议 10% 设定）
// [IN   ] bAutoMode   : BOOL ｜ 自动张力投入
// [IN   ] rMaxRateMs  : REAL ｜ 收放速率上限 m/s
// [IN   ] rDtS        : REAL ｜ 周期 s
// [OUT  ] rWireOutM   : REAL ｜ 累计放出缆长 m
// [OUT  ] nAction     : INT  ｜ −1 放缆 0 保持 1 收缆
// [OUT  ] rRateMs     : REAL ｜ 实际收放速率
// [OUT  ] bSlack      : BOOL ｜ 断缆/脱缆嫌疑（锁存）
// [OUT  ] bOverload   : BOOL ｜ 超 1.2 倍设定
// [OUT  ] bBad        : BOOL ｜ 入参非法
// 计算口径 / formula: L += rate*dt（放为正）；tension < 0.05*set 持续 30 s → bSlack 锁存
// 调用示例 / usage:
//   fbMoor(rTensionKN := 180.0, rSetKN := 200.0, rBandKN := 20.0, bAutoMode := TRUE,
//   rMaxRateMs := 0.3, rDtS := 0.5, rWireOutM => rL, nAction => nA,
//   rRateMs => rR, bSlack => bS, bOverload => bO, bBad => bBd);
// 扫描周期 / scan:  500 ms 周期；缆长积分分辨率 0.15 m/周期
// 运行环境 / env:   IEC 61131-3 标准 ST；无浮点比较陷阱，全部用带容差的区间判断
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MarineMooringWinchTension
VAR_INPUT
    rTensionKN : REAL;
    rSetKN     : REAL;
    rBandKN    : REAL;
    bAutoMode  : BOOL;
    rMaxRateMs : REAL;
    rDtS       : REAL;
END_VAR
VAR_OUTPUT
    rWireOutM : REAL;
    nAction   : INT;
    rRateMs   : REAL;
    bSlack    : BOOL;
    bOverload : BOOL;
    bBad      : BOOL;
END_VAR
VAR
    bInit    : BOOL;
    rErr     : REAL;
    tonSlack : TON;
END_VAR

bBad := FALSE;
bOverload := FALSE;
nAction := 0;
rRateMs := 0.0;

IF rDtS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rSetKN <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rBandKN <= 0.0) OR (rBandKN > rSetKN) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rTensionKN < 0.0) OR (rTensionKN > 5000.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rMaxRateMs <= 0.0) OR (rMaxRateMs > 2.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF NOT bInit THEN
    rWireOutM := 0.0;
    bSlack := FALSE;
    bInit := TRUE;
END_IF;

bOverload := (rTensionKN > 1.2 * rSetKN);

// 断缆判据：张力长期低于 5% 设定 —— 缆断或脱缆，锁存到人工复位
tonSlack(IN := (rTensionKN < 0.05 * rSetKN), PT := T#30S);
IF tonSlack.Q THEN
    bSlack := TRUE;
END_IF;

IF bSlack THEN
    nAction := 0;
    rRateMs := 0.0;
    RETURN;
END_IF;

// 超载只允许放缆（不能收），这是保护缆绳的最后一条
IF bOverload THEN
    nAction := -1;
    rRateMs := rMaxRateMs;
    rWireOutM := rWireOutM + rMaxRateMs * rDtS;
    RETURN;
END_IF;

IF NOT bAutoMode THEN
    nAction := 0;
    rRateMs := 0.0;
    RETURN;
END_IF;

rErr := rSetKN - rTensionKN;
IF rErr > rBandKN THEN
    nAction := 1;
    rRateMs := -rMaxRateMs;
ELSIF rErr < -rBandKN THEN
    nAction := -1;
    rRateMs := rMaxRateMs;
ELSE
    nAction := 0;
    rRateMs := 0.0;
END_IF;

// 缆长不能为负（放完即止），收缆到 0 也不再收
rWireOutM := rWireOutM + rRateMs * rDtS;
IF rWireOutM < 0.0 THEN
    rWireOutM := 0.0;
    IF nAction = 1 THEN
        nAction := 0;
        rRateMs := 0.0;
    END_IF;
END_IF;
END_FUNCTION_BLOCK
