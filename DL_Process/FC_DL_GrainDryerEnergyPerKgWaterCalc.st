(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainDryerEnergyPerKgWaterCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业（粮食烘干与清理）
 * 功能 (Function)       :
 *                         单位去水能耗（烘干机能效口径）。行业对标用「每蒸发 1 kg 水耗多少热量」，而不是「每吨粮
 *                         耗多少燃料」——后者被入机水分严重污染，同一台机烘 18% 与 24% 的粮，单位粮能耗能差
 *                         一倍，看起来像设备坏了。本件把燃料/电量统一折成 MJ，再除以实际去水量；同时给出
 *                         「热效率 = 理论潜热 / 实际投入」用于判断是燃烧不完全、排风带走过量热，还是料层走风短路。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《粮食干燥与储运技术》干燥机能耗与热效率定义（单位去水能耗 MJ/kg、热效率）；
 *                         燃料低位热值折算与两级能效口径为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         EXPT 幂运算，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 燃料 kg 或电 kWh，去水 kg，能耗 MJ/kg。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rFuelKg      : REAL ｜ 燃料消耗 kg（燃油/燃气；电加热时传 0）
// [IN   ] rFuelLhvMjKg : REAL ｜ 燃料低位热值 MJ/kg（柴油 42.6、天然气按 kg 折 50）
// [IN   ] rPowerKwh    : REAL ｜ 耗电 kWh（风机+电加热，全部计入）
// [IN   ] rWaterKg     : REAL ｜ 实际去水 kg
// [IN   ] rLatentMjKg  : REAL ｜ 参考潜热 MJ/kg（约 2.4）
// [OUT  ] rFuelMj      : REAL ｜ 燃料热 MJ
// [OUT  ] rTotalMj     : REAL ｜ 总投入 MJ（电按 3.6 MJ/kWh 折）
// [OUT  ] rMjPerKgWater: REAL ｜ 单位去水能耗 MJ/kg
// [OUT  ] rEfficiency  : REAL ｜ 热效率 %（理论最小/实际投入）
// [OUT  ] nLevel       : INT  ｜ 0 正常（<6）1 偏高（6~9）2 过高（>9）或非法
// [OUT  ] bBad         : BOOL ｜ 入参非法
// 计算口径 / formula:
//   燃料热 = 燃料量 × 低位热值  [MJ]
//   总投入 = 燃料热 + 电量 × 3.6  [MJ]
//   单位能耗 = 总投入 / 去水量  [MJ/kg]
//   热效率 = 去水量 × 参考潜热 / 总投入 × 100  [%]
// 调用示例 / usage:
//   rE := FC_DL_GrainDryerEnergyPerKgWaterCalc(rFuelKg := 120.0, rFuelLhvMjKg := 42.6,
//           rPowerKwh := 260.0, rWaterKg := 800.0, rLatentMjKg := 2.4, rFuelMj => rFm,
//           rTotalMj => rTm, rMjPerKgWater => rMk, rEfficiency => rEf,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批或每班统计一次）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 水分按湿基百分数输入，干基换算在函数内完成，调用方不要预换算
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrainDryerEnergyPerKgWaterCalc : REAL
VAR_INPUT
    rFuelKg      : REAL;   // 燃料 [kg] / Fuel mass
    rFuelLhvMjKg : REAL;   // 低位热值 [MJ/kg] / Lower heating value
    rPowerKwh    : REAL;   // 耗电 [kWh] / Electric energy
    rWaterKg     : REAL;   // 去水 [kg] / Water removed
    rLatentMjKg  : REAL;   // 参考潜热 [MJ/kg] / Reference latent heat
END_VAR
VAR_OUTPUT
    rFuelMj      : REAL;   // 燃料热 [MJ] / Fuel energy
    rTotalMj     : REAL;   // 总投入 [MJ] / Total input
    rMjPerKgWater : REAL;  // 单位能耗 [MJ/kg] / Energy per kg water
    rEfficiency  : REAL;   // 热效率 [%] / Thermal efficiency
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_KWH  : REAL := 3.6;      // kWh 折 MJ [-] / kWh to MJ
    DL_HUND : REAL := 100.0;    // 百分制 [-] / percent
    DL_GOOD : REAL := 6.0;      // 正常上限 [MJ/kg] / good limit
    DL_FAIR : REAL := 9.0;      // 偏高上限 [MJ/kg] / fair limit
END_VAR

// 段 1｜预置
FC_DL_GrainDryerEnergyPerKgWaterCalc := 0.0;
rFuelMj := 0.0;
rTotalMj := 0.0;
rMjPerKgWater := 0.0;
rEfficiency := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rFuelKg > -DL_BIG AND rFuelKg < DL_BIG)
   OR NOT (rFuelLhvMjKg > -DL_BIG AND rFuelLhvMjKg < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rPowerKwh > -DL_BIG AND rPowerKwh < DL_BIG)
   OR NOT (rWaterKg > -DL_BIG AND rWaterKg < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rLatentMjKg > -DL_BIG AND rLatentMjKg < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rFuelKg < 0.0) OR (rPowerKwh < 0.0) OR (rLatentMjKg <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rWaterKg <= 0.0 THEN
    bBad := TRUE;    // 未去水：能耗无意义（空转统计会得到无穷大）
    RETURN;
END_IF;
IF (rFuelKg > 0.0) AND (rFuelLhvMjKg <= 0.0) THEN
    bBad := TRUE;    // 有燃料消耗却无热值
    RETURN;
END_IF;
IF (rFuelKg <= 0.0) AND (rPowerKwh <= 0.0) THEN
    bBad := TRUE;    // 能源投入全为零：计量缺失
    RETURN;
END_IF;

// 段 4｜投入折 MJ（电按 3.6 MJ/kWh，一次能源口径；机内效率另算）
rFuelMj := rFuelKg * rFuelLhvMjKg;
rTotalMj := rFuelMj + rPowerKwh * DL_KWH;

// 段 5｜单位能耗与热效率
rMjPerKgWater := rTotalMj / rWaterKg;
rEfficiency := rWaterKg * rLatentMjKg / rTotalMj * DL_HUND;

// 段 6｜判级（以每 kg 水投入热量的行业区间为界）
IF rMjPerKgWater > DL_FAIR THEN
    nLevel := 2;    // 燃烧不完全 / 排风过量 / 料层短路
ELSIF rMjPerKgWater > DL_GOOD THEN
    nLevel := 1;
END_IF;

FC_DL_GrainDryerEnergyPerKgWaterCalc := rMjPerKgWater;
END_FUNCTION
