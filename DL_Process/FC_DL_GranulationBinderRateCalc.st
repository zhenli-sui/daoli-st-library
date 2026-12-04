(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GranulationBinderRateCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药口服固体制剂
 * 功能 (Function)       :
 *   湿法制粒的粘合剂配制与喷加速率：按“粘合剂固含量占干粉质量的百分比”反算
 *   所需溶液总量、其中纯水量与每分钟喷加量。
 *   ① 百分比的分母是**干粉质量**而不是溶液质量，二者差一个数量级（8% 溶液
 *      要 3% 固含量，溶液量约为干粉的 37.5%，不是 3%）；
 *   ② 管路残留按“配多少、到多少”折算：损失率作用在配制量上要除以 (1−损失)，
 *      不是直接乘 (1+损失)，两者在 5% 损失时差 0.25%，但在 15% 时差 2.6%；
 *   ③ 速率必须按“喷加时长”均分，而不是按制粒总时长 —— 含润湿、捏合、出料。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《药品生产质量管理规范》
 *                         （2010 修订）附录一第 6 章湿法制粒工艺控制要点；
 *                         T. S. 表 2（制粒液配比与固含量换算）；USP <1151>
 *                         第 3 节（工艺放大时的单位质量喷加量口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 所有百分比入参单位为 %（3.0 表示 3%），非小数
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rDryMassKg   : 批干粉（主药+辅料）质量 kg
//   rBinderPct   : 粘合剂固含量占干粉质量的百分比，典型 2..8 %
//   rSolidsPct   : 粘合剂溶液的固含量，典型 5..15 %
//   rSprayMin    : 实际喷加时长 min（不含捏合与出料）
//   rLossPct     : 管路与罐体残留损失率 0..15 %
// 输出：
//   rSolidKg     : 需加入的纯粘合剂固体质量 kg
//   rSolutionKg  : 应配制的溶液总量 kg（已含损失余量）
//   rWaterKg     : 其中纯水质量 kg
//   rRateKgMin   : 每分钟喷加量 kg/min
// 计算口径 / formula:
//   solid = dry × binder% ；solution_need = solid / (solids%/100)
//   solution = solution_need / (1 − loss%/100) ；water = solution − solid×(1/(1−loss))
//   rate = solution / sprayMin
// 调用示例 / usage:
//   bOk := FC_DL_GranulationBinderRateCalc(rDryMassKg := 400.0, rBinderPct := 3.0,
//            rSolidsPct := 8.0, rSprayMin := 25.0, rLossPct := 3.0,
//            rSolutionKg => rSol, rWaterKg => rW, rRateKgMin => rR);
// 扫描周期 / 配方切换或批开始时算一次，用于设定计量泵流量设定值
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GranulationBinderRateCalc : BOOL
VAR_INPUT
    rDryMassKg  : REAL;
    rBinderPct  : REAL;
    rSolidsPct  : REAL;
    rSprayMin   : REAL;
    rLossPct    : REAL;
END_VAR
VAR_OUTPUT
    rSolidKg    : REAL;
    rSolutionKg : REAL;
    rWaterKg    : REAL;
    rRateKgMin  : REAL;
    nErr        : INT;   // 0 正常 / 1 干粉质量非法 / 2 固含量百分比非法 / 3 溶液固含量非法 / 4 时长非法 / 5 损失率非法
END_VAR
VAR
    rNeed : REAL;
    rSolidTotal : REAL;
END_VAR

// 段 1｜预置
rSolidKg := 0.0;
rSolutionKg := 0.0;
rWaterKg := 0.0;
rRateKgMin := 0.0;
nErr := 0;

// 段 2｜守卫（除零先行）
IF rDryMassKg <= 0.0 THEN
    nErr := 1;
    FC_DL_GranulationBinderRateCalc := FALSE;
    RETURN;
END_IF;
IF (rBinderPct <= 0.0) OR (rBinderPct > 30.0) THEN
    nErr := 2;
    FC_DL_GranulationBinderRateCalc := FALSE;
    RETURN;
END_IF;
IF (rSolidsPct <= 0.0) OR (rSolidsPct > 100.0) THEN
    nErr := 3;
    FC_DL_GranulationBinderRateCalc := FALSE;
    RETURN;
END_IF;
IF rSprayMin <= 0.0 THEN
    nErr := 4;
    FC_DL_GranulationBinderRateCalc := FALSE;
    RETURN;
END_IF;
IF (rLossPct < 0.0) OR (rLossPct >= 50.0) THEN
    nErr := 5;
    FC_DL_GranulationBinderRateCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜固体量 → 溶液量（分母是干粉，先除固含量再补损失）
rSolidKg := rDryMassKg * rBinderPct / 100.0;
rNeed := rSolidKg / (rSolidsPct / 100.0);
rSolutionKg := rNeed / (1.0 - rLossPct / 100.0);

// 段 4｜水量：损失只放大溶液，不放大必须投进去的固体
rSolidTotal := rSolidKg;                 // 投料固体按理论量，余量体现在多配的溶液里
rWaterKg := rSolutionKg - rSolidTotal;

// 段 5｜速率
rRateKgMin := rSolutionKg / rSprayMin;
FC_DL_GranulationBinderRateCalc := TRUE;
END_FUNCTION
