(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementKilnShellHotspotCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥窑（筒体热点/红窑）
 * 功能 (Function)       : 回转窑筒体热点分级（0~3 四级）。红窑判据不能只看绝对温度：
 *                         窑皮局部脱落时温度是"跳变"而非"高位"，若只看 400°C 门限，
 *                         从 250 跳到 380 的早期征兆会全部漏掉；反之窑况波动时绝对温度
 *                         频繁擦线造成狼来了。故本件用"绝对温度对基准的偏移"与"温升速率"
 *                         两条独立判据取高者，且以窑皮本体温度基准（rNormTempC）而非
 *                         固定常数作参考，换窑型/换砖不用改代码。
 *                         温度只用于分级，不做自动降窑速动作——那由上层联锁决定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《水泥回转窑操作手册》红窑判据
 *                         与 GB 50295 水泥工厂设计规范窑体温度控制要求；
 *                         双判据取高与四级划分为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 温度 °C，速率 K/min。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rShellTempC : REAL ｜ 筒体扫描温度 °C（扫描点最大值）
// [IN   ] rRiseKpm    : REAL ｜ 该点温升速率 K/min
// [IN   ] rNormTempC  : REAL ｜ 该窑段正常筒体温度 °C（窑皮完好时基准）
// [OUT  ] rOverTempK  : REAL ｜ 超基准温度 K
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 关注 2 报警 3 紧急
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 超温量      : REAL ｜ K，非法时返回 -1.0
// 计算口径 / formula: 超温=实测−基准；分级取"超温档"与"温升档"较高者
// 调用示例 / usage:
//   rO := FC_DL_CementKilnShellHotspotCalc(rShellTempC := 412.0, rRiseKpm := 1.5,
//           rNormTempC := 300.0, rOverTempK => rOv, nLevel => nLv, bBad => bB);
// 扫描周期 / 1~5 s（红外扫描仪每转一圈刷新一次，需快于窑转速 1/10）
// 运行环境 / env:   IEC 61131-3 标准 ST；单点口径，全窑分段须按段循环调用取最高级
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementKilnShellHotspotCalc : REAL
VAR_INPUT
    rShellTempC : REAL;   // 筒体温度 [C] / Shell temperature [C]
    rRiseKpm    : REAL;   // 温升速率 [K/min] / Rise rate [K/min]
    rNormTempC  : REAL;   // 正常基准 [C] / Normal baseline [C]
END_VAR
VAR_OUTPUT
    rOverTempK : REAL;   // 超温量 [K] / Overtemperature [K]
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    nByTemp : INT;   // 温度档 / Level by temperature
    nByRate : INT;   // 速率档 / Level by rate
END_VAR
VAR CONSTANT
    DL_BIG       : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_ABS_RED   : REAL := 400.0;    // 红窑绝对门限 [C] / Absolute red-shell limit
    DL_OV_L1     : REAL := 40.0;     // 超温 1 级 [K] / Overtemp level 1
    DL_OV_L2     : REAL := 80.0;     // 超温 2 级 [K] / Overtemp level 2
    DL_OV_L3     : REAL := 120.0;    // 超温 3 级 [K] / Overtemp level 3
    DL_RT_L1     : REAL := 3.0;      // 速率 1 级 [K/min] / Rate level 1
    DL_RT_L2     : REAL := 5.0;      // 速率 2 级 [K/min] / Rate level 2
    DL_RT_L3     : REAL := 8.0;      // 速率 3 级 [K/min] / Rate level 3
END_VAR

// 段 1｜预置
FC_DL_CementKilnShellHotspotCalc := -1.0;
rOverTempK := 0.0;
nLevel := 0;
bBad := FALSE;
nByTemp := 0;
nByRate := 0;

// 段 2｜非有限拦截
IF NOT (rShellTempC > -DL_BIG AND rShellTempC < DL_BIG)
   OR NOT (rRiseKpm > -DL_BIG AND rRiseKpm < DL_BIG)
   OR NOT (rNormTempC > -DL_BIG AND rNormTempC < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：窑皮完好时温度不可能为负；基准须为正
IF (rShellTempC < 0.0) OR (rNormTempC <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜超温量与温度档
rOverTempK := rShellTempC - rNormTempC;
IF rOverTempK >= DL_OV_L3 THEN
    nByTemp := 3;
ELSIF rOverTempK >= DL_OV_L2 THEN
    nByTemp := 2;
ELSIF rOverTempK >= DL_OV_L1 THEN
    nByTemp := 1;
ELSE
    nByTemp := 0;
END_IF;
// 绝对门限兜底：基准设定偏高的窑段不能因此免报
IF rShellTempC >= DL_ABS_RED THEN
    IF nByTemp < 2 THEN
        nByTemp := 2;
    END_IF;
END_IF;

// 段 5｜温升速率档（跳变是窑皮脱落的直接征兆）
IF rRiseKpm >= DL_RT_L3 THEN
    nByRate := 3;
ELSIF rRiseKpm >= DL_RT_L2 THEN
    nByRate := 2;
ELSIF rRiseKpm >= DL_RT_L1 THEN
    nByRate := 1;
ELSE
    nByRate := 0;
END_IF;

// 段 6｜取高者
IF nByTemp >= nByRate THEN
    nLevel := nByTemp;
ELSE
    nLevel := nByRate;
END_IF;

FC_DL_CementKilnShellHotspotCalc := rOverTempK;
END_FUNCTION
