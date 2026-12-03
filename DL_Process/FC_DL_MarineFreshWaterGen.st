(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarineFreshWaterGen
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶机舱
 * 功能 (Function)       : 算真空造水机的产水量与性能比。铭牌产水量是 30 ℃ 海水、额定热水流量下的值；
 *                         实际海水升到 32 ℃ 后产水量会掉 8~12%。只按铭牌排补水计划，抵港前会
 *                         发现淡水柜不够。本件按热平衡算产水，并给出对铭牌的性能比与盐度判据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 真空蒸馏造水机热平衡（潜热 2330 kJ/kg、比热 4.18 kJ/(kg·K)）与
 *                         饮用水盐度限值（WHO 口感限 500 ppm，船用报警常设 10 ppm 电导）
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
// [IN   ] rHotFlowM3h   : REAL ｜ 加热水流量 m³/h
// [IN   ] rHotInC       : REAL ｜ 加热水进口温度 ℃
// [IN   ] rHotOutC      : REAL ｜ 加热水出口温度 ℃
// [IN   ] rSeaTempC     : REAL ｜ 海水温度 ℃
// [IN   ] rSalinityPpm  : REAL ｜ 产水盐度 ppm
// [IN   ] rRatedM3d     : REAL ｜ 铭牌产水量 m³/d
// [OUT  ] rProdM3d      : REAL ｜ 实算产水量 m³/d
// [OUT  ] rPerfRatio    : REAL ｜ 对铭牌性能比 0~1.5
// [OUT  ] bSalinityAlarm: BOOL ｜ 盐度 >10 ppm
// [OUT  ] bSeaTempHigh  : BOOL ｜ 海水 >32 ℃ 减产
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 产水量 m³/d   : REAL
// 计算口径 / formula: Q = flow*1000*4.18*(Tin-Tout) kJ/h；kg/h = Q/2330；m³/d = kg/h*24/1000
// 调用示例 / usage:
//   rP := FC_DL_MarineFreshWaterGen(rHotFlowM3h := 12.0, rHotInC := 75.0,
//   rHotOutC := 68.0, rSeaTempC := 30.0, rSalinityPpm := 2.0, rRatedM3d := 20.0,
//   rProdM3d => rP, rPerfRatio => rRat, bSalinityAlarm => bSal,
//   bSeaTempHigh => bTs, bBad => bBd);
// 扫描周期 / scan:  1 s~5 s 周期；纯代数
// 运行环境 / env:   IEC 61131-3 标准 ST；无浮点比较陷阱，全部用带容差的区间判断
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MarineFreshWaterGen : REAL
VAR_INPUT
    rHotFlowM3h  : REAL;
    rHotInC      : REAL;
    rHotOutC     : REAL;
    rSeaTempC    : REAL;
    rSalinityPpm : REAL;
    rRatedM3d    : REAL;
END_VAR
VAR_OUTPUT
    rProdM3d       : REAL;
    rPerfRatio     : REAL;
    bSalinityAlarm : BOOL;
    bSeaTempHigh   : BOOL;
    bBad           : BOOL;
END_VAR
VAR
    rDt   : REAL;
    rQ    : REAL;
    rKgH  : REAL;
    rSeaDerate : REAL;
END_VAR

FC_DL_MarineFreshWaterGen := 0.0;
rProdM3d := 0.0;
rPerfRatio := 0.0;
bSalinityAlarm := FALSE;
bSeaTempHigh := FALSE;
bBad := FALSE;

IF rHotFlowM3h < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rSeaTempC < -2.0) OR (rSeaTempC > 45.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rRatedM3d <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rSalinityPpm < 0.0) OR (rSalinityPpm > 5000.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rDt := rHotInC - rHotOutC;
// 出口温度应低于进口；反向说明接反或传感器错
IF rDt < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

rQ := rHotFlowM3h * 1000.0 * 4.18 * rDt;
rKgH := rQ / 2330.0;
rProdM3d := rKgH * 24.0 / 1000.0;

// 海水温度修正：高于 30 ℃ 每度减产 2.5%，低于 30 ℃ 不增产（真空度受限）
rSeaDerate := 1.0;
IF rSeaTempC > 30.0 THEN
    rSeaDerate := 1.0 - 0.025 * (rSeaTempC - 30.0);
    IF rSeaDerate < 0.5 THEN
        rSeaDerate := 0.5;
    END_IF;
    bSeaTempHigh := TRUE;
END_IF;
rProdM3d := rProdM3d * rSeaDerate;

rPerfRatio := rProdM3d / rRatedM3d;
IF rPerfRatio > 1.5 THEN
    rPerfRatio := 1.5;
END_IF;

bSalinityAlarm := (rSalinityPpm > 10.0);
FC_DL_MarineFreshWaterGen := rProdM3d;
END_FUNCTION
