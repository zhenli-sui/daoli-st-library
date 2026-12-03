(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassBatchRecipeCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·玻璃深加工（配合料配料）
 * 功能 (Function)       : 由玻璃成品目标氧化物含量反算三原料配料单（硅砂/纯碱/石灰石）。
 *                         三个目标各自只由一个主料供给，故可顺序正解，无需最小二乘。
 *                         注意配合料总量必然**大于** 100kg：纯碱与石灰石以碳酸盐形式加入，
 *                         CO2 在熔化中全部逸出，故"配料 100kg 出 100kg 玻璃"是常见误算，
 *                         实际料耗比约 1.15~1.25，本件输出该比值供成本核算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《玻璃工艺学》配合料计算章
 *                         （氧化物→原料按含量正解、灼烧减量）与 GB/T 1347 钠钙硅玻璃成分；
 *                         三料顺序正解与料耗比输出为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 目标与原料含量均为质量百分比 %，输出 kg/100kg 玻璃。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSio2Pct    : REAL ｜ 成品 SiO2 目标 %
// [IN   ] rNa2oPct    : REAL ｜ 成品 Na2O 目标 %
// [IN   ] rCaoPct     : REAL ｜ 成品 CaO 目标 %
// [IN   ] rSandSio2Pct: REAL ｜ 硅砂 SiO2 含量 %
// [IN   ] rSodaNa2oPct: REAL ｜ 纯碱折算 Na2O 含量 %（纯碱 58.5 左右）
// [IN   ] rLsCaoPct   : REAL ｜ 石灰石 CaO 含量 %（纯石灰石 56 左右）
// [OUT  ] rSandKg     : REAL ｜ 硅砂用量 kg/100kg 玻璃
// [OUT  ] rSodaKg     : REAL ｜ 纯碱用量 kg/100kg 玻璃
// [OUT  ] rLsKg       : REAL ｜ 石灰石用量 kg/100kg 玻璃
// [OUT  ] rTotalKg    : REAL ｜ 配合料总量 kg/100kg 玻璃
// [OUT  ] rYieldRatio : REAL ｜ 料耗比 = 总量/100
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 目标偏离 2 目标不自洽
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 配合料总量  : REAL ｜ kg，非法时返回 -1.0
// 计算口径 / formula: 砂=SiO2目标/砂含量；纯碱=Na2O目标/折算含量；石灰石=CaO目标/含量
// 调用示例 / usage:
//   rT := FC_DL_GlassBatchRecipeCalc(rSio2Pct := 72.0, rNa2oPct := 13.5, rCaoPct := 10.5,
//           rSandSio2Pct := 99.3, rSodaNa2oPct := 58.5, rLsCaoPct := 55.0,
//           rSandKg => rSd, rSodaKg => rSo, rLsKg => rLs, rTotalKg => rTot,
//           rYieldRatio => rY, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（换品种或改配方时调用一次，不需周期扫描）
// 运行环境 / env:   IEC 61131-3 标准 ST；三主料口径，含碎玻璃/澄清剂时须另配补偿件
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GlassBatchRecipeCalc : REAL
VAR_INPUT
    rSio2Pct     : REAL;   // SiO2 目标 [%] / Silica target [%]
    rNa2oPct     : REAL;   // Na2O 目标 [%] / Soda target [%]
    rCaoPct      : REAL;   // CaO 目标 [%] / Lime target [%]
    rSandSio2Pct : REAL;   // 硅砂含量 [%] / Sand SiO2 [%]
    rSodaNa2oPct : REAL;   // 纯碱折算 [%] / Soda Na2O equivalent [%]
    rLsCaoPct    : REAL;   // 石灰石含量 [%] / Limestone CaO [%]
END_VAR
VAR_OUTPUT
    rSandKg     : REAL;   // 硅砂 [kg] / Sand [kg]
    rSodaKg     : REAL;   // 纯碱 [kg] / Soda ash [kg]
    rLsKg       : REAL;   // 石灰石 [kg] / Limestone [kg]
    rTotalKg    : REAL;   // 总量 [kg] / Total [kg]
    rYieldRatio : REAL;   // 料耗比 [-] / Batch to glass ratio [-]
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rSumPct : REAL;   // 目标合计 [%] / Target sum [%]
    rDevPct : REAL;   // 合计偏差 [%] / Sum deviation [%]
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS    : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_SUM_OK : REAL := 2.0;      // 合计近 100 允差 [%] / Sum tolerance [%]
    DL_SUM_MX : REAL := 5.0;      // 合计硬允差 [%] / Sum hard limit [%]
END_VAR

// 段 1｜预置
FC_DL_GlassBatchRecipeCalc := -1.0;
rSandKg := 0.0;
rSodaKg := 0.0;
rLsKg := 0.0;
rTotalKg := 0.0;
rYieldRatio := 0.0;
nLevel := 0;
bBad := FALSE;
rSumPct := 0.0;
rDevPct := 0.0;

// 段 2｜非有限拦截
IF NOT (rSio2Pct > -DL_BIG AND rSio2Pct < DL_BIG)
   OR NOT (rNa2oPct > -DL_BIG AND rNa2oPct < DL_BIG)
   OR NOT (rCaoPct > -DL_BIG AND rCaoPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rSandSio2Pct > -DL_BIG AND rSandSio2Pct < DL_BIG)
   OR NOT (rSodaNa2oPct > -DL_BIG AND rSodaNa2oPct < DL_BIG)
   OR NOT (rLsCaoPct > -DL_BIG AND rLsCaoPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：三个原料含量都是分母，须显著为正且不得超过 100
IF (rSandSio2Pct <= DL_EPS) OR (rSodaNa2oPct <= DL_EPS) OR (rLsCaoPct <= DL_EPS) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rSandSio2Pct > 100.0) OR (rSodaNa2oPct > 100.0) OR (rLsCaoPct > 100.0) THEN
    bBad := TRUE;   // 含量超 100% 说明单位或录入错
    RETURN;
END_IF;
IF (rSio2Pct < 0.0) OR (rNa2oPct < 0.0) OR (rCaoPct < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜三料顺序正解（各氧化物只由主料供给，故互不耦合）
rSandKg := rSio2Pct / (rSandSio2Pct / 100.0);
rSodaKg := rNa2oPct / (rSodaNa2oPct / 100.0);
rLsKg := rCaoPct / (rLsCaoPct / 100.0);
rTotalKg := rSandKg + rSodaKg + rLsKg;
rYieldRatio := rTotalKg / 100.0;

// 段 5｜目标自洽性：三氧化物合计应接近 100（余量为 MgO/Al2O3/K2O 等未建模组分）
rSumPct := rSio2Pct + rNa2oPct + rCaoPct;
rDevPct := rSumPct - 100.0;
IF rDevPct < 0.0 THEN
    rDevPct := 0.0 - rDevPct;
END_IF;
IF rDevPct > DL_SUM_MX THEN
    nLevel := 2;   // 合计离 100 太远，配方本身有漏项
ELSIF rDevPct > DL_SUM_OK THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_GlassBatchRecipeCalc := rTotalKg;
END_FUNCTION
