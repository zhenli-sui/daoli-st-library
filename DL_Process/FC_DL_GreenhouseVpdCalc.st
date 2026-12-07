(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GreenhouseVpdCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业温室
 * 功能 (Function)       : 算饱和水汽压差 VPD（kPa）。温室里真正决定蒸腾的不是相对
 *                         湿度，而是 VPD：同样 80%RH，15℃ 时 VPD 只有 0.34kPa（蒸腾
 *                         几乎停），30℃ 时 0.85kPa（蒸腾正常）。只按 RH 控湿的温室，
 *                         中午闷、清晨涝。本件按 Tetens 式算叶片饱和水汽压与空气实际
 *                         水汽压之差，并同时给出"叶片—空气"与"空气饱和差"两个口径：
 *                         前者用叶温（受补光与辐射影响可比气温高 1~3℃），后者是气象
 *                         台口径，两者不可混用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 FAO-56 第 3 章式 11（Tetens）
 *                         与温室 VPD 栽培阈值惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 温度 ℃、湿度 %；rLeafOffsetC 为叶温相对气温的偏移（无辐射
 *                         测量时给 0）。VPD 恒 ≥0，计算值小于 0 一律按 0 报，不返回
 *                         负值——负 VPD 是传感器错，不是物理量。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rAirTempC    : REAL ｜ 气温 ℃
// [IN   ] rRhPercent   : REAL ｜ 相对湿度 %
// [IN   ] rLeafOffsetC : REAL ｜ 叶温偏移 ℃（叶温 = 气温 + 偏移）
// [IN   ] rVpdLowKpa   : REAL ｜ 偏低阈值（如 0.4）
// [IN   ] rVpdHighKpa  : REAL ｜ 偏高阈值（如 1.2）
// [OUT  ] rVpdKpa      : REAL ｜ 叶片—空气 VPD
// [OUT  ] rAirVpdKpa   : REAL ｜ 空气口径 VPD（叶温偏移置 0 的结果）
// [OUT  ] rSvpLeafKpa  : REAL ｜ 叶片温度下饱和水汽压
// [OUT  ] rEaKpa       : REAL ｜ 空气实际水汽压
// [OUT  ] nStressLevel : INT  ｜ 0 正常 1 偏低 2 偏高 3 极端（<0.2 或 >2.0）
// [OUT  ] bBad         : BOOL ｜ 湿度越界
// [RET  ] VPD kPa      : REAL
// 计算口径 / formula: es = 0.6108*EXP(17.27*T/(T+237.3))；ea = es(air)*RH/100；
//                     VPD = es(leaf) - ea（下限 0）
// 调用示例 / usage: r := FC_DL_GreenhouseVpdCalc(rAirTempC := 26.0, rRhPercent := 70.0,
//   rLeafOffsetC := 1.5, rVpdLowKpa := 0.4, rVpdHighKpa := 1.2, rVpdKpa => rVpd,
//   rAirVpdKpa => rAirVpd, rSvpLeafKpa => rSvp, rEaKpa => rEa, nStressLevel => nLv,
//   bBad => bBd);
// 扫描周期 / scan:  1 s 级调用即可；纯代数运算，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；EXP 为内建，跨平台一致
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GreenhouseVpdCalc : REAL
VAR_INPUT
    rAirTempC    : REAL;
    rRhPercent   : REAL;
    rLeafOffsetC : REAL := 0.0;
    rVpdLowKpa   : REAL := 0.4;
    rVpdHighKpa  : REAL := 1.2;
END_VAR
VAR_OUTPUT
    rVpdKpa      : REAL;
    rAirVpdKpa   : REAL;
    rSvpLeafKpa  : REAL;
    rEaKpa       : REAL;
    nStressLevel : INT;
    bBad         : BOOL;
END_VAR
VAR
    rSvpAir  : REAL;
    rLeafT   : REAL;
    rRhFrac  : REAL;
END_VAR

FC_DL_GreenhouseVpdCalc := 0.0;
rVpdKpa := 0.0;
rAirVpdKpa := 0.0;
rSvpLeafKpa := 0.0;
rEaKpa := 0.0;
nStressLevel := 0;
bBad := FALSE;

IF (rRhPercent < 0.0) OR (rRhPercent > 100.0) OR (rAirTempC < -40.0) OR (rAirTempC > 70.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rRhFrac := rRhPercent / 100.0;

// Tetens 式（FAO-56 式 11）
rSvpAir := 0.6108 * EXP(17.27 * rAirTempC / (rAirTempC + 237.3));
rEaKpa := rSvpAir * rRhFrac;

rLeafT := rAirTempC + rLeafOffsetC;
rSvpLeafKpa := 0.6108 * EXP(17.27 * rLeafT / (rLeafT + 237.3));

rVpdKpa := rSvpLeafKpa - rEaKpa;
IF rVpdKpa < 0.0 THEN
    rVpdKpa := 0.0;   // 负 VPD 只可能是传感器错，按 0 报并交由上层判坏
END_IF;

rAirVpdKpa := rSvpAir - rEaKpa;
IF rAirVpdKpa < 0.0 THEN
    rAirVpdKpa := 0.0;
END_IF;

IF rVpdKpa < 0.2 THEN
    nStressLevel := 3;
ELSIF rVpdKpa > 2.0 THEN
    nStressLevel := 3;
ELSIF rVpdKpa < rVpdLowKpa THEN
    nStressLevel := 1;
ELSIF rVpdKpa > rVpdHighKpa THEN
    nStressLevel := 2;
ELSE
    nStressLevel := 0;
END_IF;

FC_DL_GreenhouseVpdCalc := rVpdKpa;
END_FUNCTION
