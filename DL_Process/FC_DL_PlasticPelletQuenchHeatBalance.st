(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticPelletQuenchHeatBalance
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑挤出（水下切粒水温）
 * 功能 (Function)       :
 *   水下切粒水温需求：熔体带入的热量必须被切粒水带走，否则颗粒粘连、结块。
 *   现场常按固定水温设，产量一调就出问题；本件按热平衡算需要的温升与水量。
 * 溯源 (Origin)         : 道莅自研 · 依据 <水下切粒系统操作手册> 第 4 节水温与产量匹配 与 <传热学> 水比热
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 产量 kg/h、比热 kJ/(kg·K)、水温 °C、水流量 m3/h
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rOutKgH      产量 [kg/h]
//   rCpKjKgK     熔体比热 [kJ/(kg·K)]
//   rMeltC       熔体温度 [°C]
//   rWaterInC    切粒水进水温度 [°C]
//   rWaterOutC   切粒水回水温度 [°C]（实测，用于反算已带走热量）
//   rWaterM3H    切粒水流量 [m3/h]
// 计算口径 / formula:
//   P_melt = out × cp × (melt - water_out) / 3600            [kW] 需带走的热
//   P_water = water_m3h × 4.186 × 1000 × (out - in) / 3600   [kW] 实际带走
//   比值 = P_water / P_melt，<1 说明水量或温差不够，颗粒会粘
// 调用示例 / usage:
//   rRatio := FC_DL_PlasticPelletQuenchHeatBalance(rOutKgH := 1200.0, rCpKjKgK := 2.0,
//           rMeltC := 250.0, rWaterInC := 28.0, rWaterOutC := 42.0,
//           rWaterM3H := 25.0, rNeedKw => rNeed, bAdequate => bOk);
// 扫描周期 / 每 10 s（水温与水量是慢变量）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasticPelletQuenchHeatBalance : REAL
VAR_INPUT
    rOutKgH      : REAL;  // 产量 [kg/h]
    rCpKjKgK     : REAL;  // 熔体比热 [kJ/(kg·K)]
    rMeltC       : REAL;  // 熔温 [°C]
    rWaterInC    : REAL;  // 进水温度 [°C]
    rWaterOutC   : REAL;  // 回水温度 [°C]
    rWaterM3H    : REAL;  // 水流量 [m3/h]
END_VAR
VAR_OUTPUT
    rNeedKw      : REAL;  // 需带走热功率 [kW]
    rGotKw       : REAL;  // 实际带走热功率 [kW]
    bAdequate    : BOOL;  // TRUE = 换热充足
END_VAR
VAR CONSTANT
    DL_W_CP  : REAL := 4.186;   // 水比热 kJ/(kg·K)
    DL_KG_M3 : REAL := 1000.0;
    DL_3600  : REAL := 3600.0;
    DL_ZERO  : REAL := 0.0001;
END_VAR
VAR
    rRatio : REAL;
END_VAR

// 段 1｜预置
rNeedKw := 0.0;
rGotKw := 0.0;
rRatio := 0.0;
bAdequate := FALSE;

// 段 2｜需带走与已带走
IF (rMeltC > rWaterOutC) AND (rOutKgH > DL_ZERO) THEN
    rNeedKw := rOutKgH * rCpKjKgK * (rMeltC - rWaterOutC) / DL_3600;
END_IF;
IF (rWaterOutC > rWaterInC) AND (rWaterM3H > DL_ZERO) THEN
    rGotKw := rWaterM3H * DL_W_CP * DL_KG_M3 * (rWaterOutC - rWaterInC) / DL_3600;
END_IF;

// 段 3｜比值（>1 才有余量）
IF rNeedKw > DL_ZERO THEN
    rRatio := rGotKw / rNeedKw;
    bAdequate := rRatio >= 1.0;
END_IF;

FC_DL_PlasticPelletQuenchHeatBalance := rRatio;
END_FUNCTION
