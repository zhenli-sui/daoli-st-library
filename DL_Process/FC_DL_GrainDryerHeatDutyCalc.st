(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainDryerHeatDutyCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业（粮食烘干与清理）
 * 功能 (Function)       :
 *                         烘干机热负荷与去水量。热负荷不是「水分×潜热」一项：谷物本身要从入口温度升到出口
 *                         温度，这部分显热在逆流式烘干机里占 20%~30%；而蒸发潜热随热风温度下降（100 °C 时
 *                         约 2257 kJ/kg，20 °C 时约 2457 kJ/kg），用固定 2260 算低温烘干会低估约 8%。
 *                         本件先由湿基水分反解绝干物质量，再求去水量，最后把蒸发潜热与谷物显热相加并计散热
 *                         损失，输出热负荷 kW 与去水 kg/h 两个量——后者又是单位能耗的分母，必须口径一致。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《粮食干燥与储运技术》热风干燥热平衡（蒸发潜热 + 物料显热 + 散热损失）、
 *                         GB/T 5497 湿基水分定义；潜热随温度线性近似与绝干基准反解为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         EXPT 幂运算，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 质量 kg，水分湿基 %，温度 °C，热负荷 kW。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rWetMassKg   : REAL ｜ 入机湿粮质量 kg（每批或每小时）
// [IN   ] rMoistInPct  : REAL ｜ 入口水分（湿基）%
// [IN   ] rMoistOutPct : REAL ｜ 出口水分（湿基）%
// [IN   ] rAirTempC    : REAL ｜ 热风温度 °C（用于潜热修正）
// [IN   ] rGrainInC    : REAL ｜ 粮食入口温度 °C
// [IN   ] rGrainOutC   : REAL ｜ 粮食出口温度 °C
// [IN   ] rCpGrain     : REAL ｜ 谷物比热 kJ/(kg·K)（小麦约 1.6）
// [IN   ] rLossPct     : REAL ｜ 散热与排风损失 %（10~20）
// [OUT  ] rDryMassKg   : REAL ｜ 绝干物质量 kg
// [OUT  ] rWaterKg     : REAL ｜ 去水量 kg
// [OUT  ] rHeatKw      : REAL ｜ 热负荷 kW
// [OUT  ] rLatentKjKg  : REAL ｜ 本次采用的蒸发潜热 kJ/kg
// [OUT  ] nLevel       : INT  ｜ 0 合法 1 去水偏大（需分级干燥）2 入参非法
// 计算口径 / formula:
//   绝干质量 = 湿粮质量 × (1 − 入口水分/100)
//   出口湿粮质量 = 绝干质量 / (1 − 出口水分/100)
//   去水量 = 入口湿粮质量 − 出口湿粮质量  [kg]
//   潜热 ≈ 2500 − 2.36 × 热风温度  [kJ/kg]（线性近似，20~150 °C 区间误差 <2%）
//   热负荷 = [去水量 × 潜热 + 绝干质量 × cp × (出口温度 − 入口温度)] / 3600 / (1 − 损失%)  [kW]
// 调用示例 / usage:
//   rQ := FC_DL_GrainDryerHeatDutyCalc(rWetMassKg := 10000.0, rMoistInPct := 22.0,
//           rMoistOutPct := 14.0, rAirTempC := 90.0, rGrainInC := 20.0, rGrainOutC := 45.0,
//           rCpGrain := 1.6, rLossPct := 15.0, rDryMassKg => rMd, rWaterKg => rWt,
//           rHeatKw => rQk, rLatentKjKg => rLt, nLevel => nLv);
// 扫描周期 / 事件触发（每批入机参数确定后核算一次），不参与周期扫描
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 水分按湿基百分数输入，干基换算在函数内完成，调用方不要预换算
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrainDryerHeatDutyCalc : REAL
VAR_INPUT
    rWetMassKg   : REAL;   // 湿粮质量 [kg] / Wet grain mass
    rMoistInPct  : REAL;   // 入口水分 [%] / Inlet moisture (wet basis)
    rMoistOutPct : REAL;   // 出口水分 [%] / Outlet moisture (wet basis)
    rAirTempC    : REAL;   // 热风温度 [C] / Hot air temperature
    rGrainInC    : REAL;   // 粮入口温度 [C] / Grain inlet temperature
    rGrainOutC   : REAL;   // 粮出口温度 [C] / Grain outlet temperature
    rCpGrain     : REAL;   // 谷物比热 [kJ/(kg*K)] / Grain specific heat
    rLossPct     : REAL;   // 散热损失 [%] / Heat loss
END_VAR
VAR_OUTPUT
    rDryMassKg  : REAL;   // 绝干质量 [kg] / Dry matter mass
    rWaterKg    : REAL;   // 去水量 [kg] / Water removed
    rHeatKw     : REAL;   // 热负荷 [kW] / Heat duty
    rLatentKjKg : REAL;   // 蒸发潜热 [kJ/kg] / Latent heat used
    nLevel      : INT;    // 等级 / Level
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_SEC  : REAL := 3600.0;   // kJ/h 折 kW [-] / seconds per hour
    DL_H0   : REAL := 2500.0;   // 潜热截距 [kJ/kg] / Latent intercept
    DL_HK   : REAL := 2.36;     // 潜热斜率 [kJ/(kg*K)] / Latent slope
    DL_DROP : REAL := 10.0;     // 单程建议最大降水 [%] / Single pass moisture drop
END_VAR
VAR
    rDryOutKg : REAL;   // 出口湿粮质量 [kg] / Outlet wet mass
    rSensKj   : REAL;   // 显热 [kJ] / Sensible heat
    rLatKj    : REAL;   // 潜热 [kJ] / Latent heat
    rKeep     : REAL;   // 热有效系数 [-] / Heat effectiveness
END_VAR

// 段 1｜预置
FC_DL_GrainDryerHeatDutyCalc := 0.0;
rDryMassKg := 0.0;
rWaterKg := 0.0;
rHeatKw := 0.0;
rLatentKjKg := DL_H0;
nLevel := 0;
rDryOutKg := 0.0;
rSensKj := 0.0;
rLatKj := 0.0;
rKeep := 1.0;

// 段 2｜非有限拦截
IF NOT (rWetMassKg > -DL_BIG AND rWetMassKg < DL_BIG)
   OR NOT (rMoistInPct > -DL_BIG AND rMoistInPct < DL_BIG) THEN
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rMoistOutPct > -DL_BIG AND rMoistOutPct < DL_BIG)
   OR NOT (rAirTempC > -DL_BIG AND rAirTempC < DL_BIG) THEN
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rGrainInC > -DL_BIG AND rGrainInC < DL_BIG)
   OR NOT (rGrainOutC > -DL_BIG AND rGrainOutC < DL_BIG) THEN
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rCpGrain > -DL_BIG AND rCpGrain < DL_BIG)
   OR NOT (rLossPct > -DL_BIG AND rLossPct < DL_BIG) THEN
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸：水分必须在 (0,100)，出口不得高于入口
IF (rWetMassKg <= 0.0) OR (rCpGrain <= 0.0) THEN
    nLevel := 2;
    RETURN;
END_IF;
IF (rMoistInPct <= 0.0) OR (rMoistInPct >= 100.0) OR (rMoistOutPct <= 0.0) OR (rMoistOutPct >= 100.0) THEN
    nLevel := 2;    // 湿基水分不能到 100%（否则绝干质量为零）
    RETURN;
END_IF;
IF rMoistOutPct > rMoistInPct THEN
    nLevel := 2;    // 出口水分高于入口：不是烘干工况
    RETURN;
END_IF;
IF (rLossPct < 0.0) OR (rLossPct >= 100.0) THEN
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜绝干反解与去水量（湿基口径，不能直接相减百分比）
rDryMassKg := rWetMassKg * (1.0 - rMoistInPct / 100.0);
rDryOutKg := rDryMassKg / (1.0 - rMoistOutPct / 100.0);
rWaterKg := rWetMassKg - rDryOutKg;

// 段 5｜潜热（随热风温度下降）与显热
rLatentKjKg := DL_H0 - DL_HK * rAirTempC;
IF rLatentKjKg < 2250.0 THEN
    rLatentKjKg := 2250.0;    // 高温段的经验下限，避免线性外推到不物理的值
END_IF;
rLatKj := rWaterKg * rLatentKjKg;
rSensKj := rDryMassKg * rCpGrain * (rGrainOutC - rGrainInC);
IF rSensKj < 0.0 THEN
    rSensKj := 0.0;    // 出口低于入口（冷却段）不计入干燥热负荷
END_IF;

// 段 6｜热负荷（除以有效系数把散热与排风损失折回燃料侧）
rKeep := 1.0 - rLossPct / 100.0;
rHeatKw := (rLatKj + rSensKj) / DL_SEC / rKeep;

// 段 7｜工艺提示：单程降水过大易产生裂纹（稻谷尤甚），提示分级干燥
IF (rMoistInPct - rMoistOutPct) > DL_DROP THEN
    nLevel := 1;
END_IF;

FC_DL_GrainDryerHeatDutyCalc := rHeatKw;
END_FUNCTION
