(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistTransformerLossTocCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（能效 TOC 比选）
 * 功能 (Function)       :
 *   变压器「总拥有费用」（TOC）比选：空载损耗与负载损耗都折算成电费现值，
 *   与购置价相加，再比较两台候选机型。
 *   为什么不能只比购置价：一台贵 8 千的变压器，如果空载损耗低 300 W，在 40% 负载、
 *   0.6 元/kWh 的工况下 8 年就能把那 8 千省回来；只看报价单必然选到高耗能的型号。
 *   折算用的不是简单相加，而是按年运行小时与折现率求现值——这两项都可以调。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 20052 电力变压器能效限定值
 *                         及能效等级（空载/负载损耗限值）、GB/T 13462 电力变压器
 *                         经济运行（损耗折算与经济负载率）、IEC 60076-20 能效；
 *                         TOC 折现模型为本件自定口径
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 损耗单位 W、价格元、电价元/kWh、寿命年、折现率小数（0.06）；
 *                         年运行小时按工况给（两班制 ≈ 6000，连续 ≈ 8000）；
 *                         输出两台 TOC 与差值，差值 <0 表示 1 号更省
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   年损耗电量 E = (P0 + β²·Pk) × h / 1000       [kWh]，β = 平均负载系数
//   年电费 C = E × price
//   现值 PV = C × Σ_{t=1..N} 1/(1+r)^t  ≈ C × N × k_pv（k_pv 用等比级数闭式）
//   TOC = 购置价 + PV
// 调用示例 / usage:
//   rD := FC_DL_DistTransformerLossTocCalc(rPrice1Yuan := 68000.0, rP0W1 := 1100.0, rPkW1 := 9600.0,
//           rPrice2Yuan := 76000.0, rP0W2 := 780.0, rPkW2 := 9200.0, rLoadFactor := 0.4,
//           rHoursY := 8000.0, rPriceKwh := 0.62, rYears := 10.0, rDiscount := 0.06,
//           rToc1Yuan => rT1, rToc2Yuan => rT2, rDiffYuan => rD, nBetter => nB);
// 扫描周期 / 按需（采购比选、能效评估时一次计算）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_DistTransformerLossTocCalc : REAL
VAR_INPUT
    rPrice1Yuan  : REAL;  // 1 号购置价 [元]
    rP0W1        : REAL;  // 1 号空载损耗 [W]
    rPkW1        : REAL;  // 1 号负载损耗（额定）[W]
    rPrice2Yuan  : REAL;  // 2 号购置价 [元]
    rP0W2        : REAL;  // 2 号空载损耗 [W]
    rPkW2        : REAL;  // 2 号负载损耗 [W]
    rLoadFactor  : REAL;  // 平均负载系数 β（0~1）
    rHoursY      : REAL;  // 年运行小时 [h]
    rPriceKwh    : REAL;  // 电价 [元/kWh]
    rYears       : REAL;  // 寿命期 [年]
    rDiscount    : REAL;  // 折现率（小数）
END_VAR
VAR_OUTPUT
    rToc1Yuan : REAL;  // 1 号总拥有费用 [元]
    rToc2Yuan : REAL;  // 2 号总拥有费用 [元]
    rDiffYuan : REAL;  // TOC1 - TOC2，负值表示 1 号更省
    nBetter   : INT;   // 1 或 2，TOC 更低者
END_VAR
VAR CONSTANT
    DL_1000 : REAL := 1000.0;
    DL_EPS  : REAL := 0.0001;
    DL_BMAX : REAL := 1.5;
END_VAR
VAR
    rBeta : REAL;
    rAnn1 : REAL;
    rAnn2 : REAL;
    rKpv  : REAL;
    rQ    : REAL;
    rN    : REAL;
    nI    : INT;
END_VAR

// 段 1｜预置
rToc1Yuan := 0.0;
rToc2Yuan := 0.0;
rDiffYuan := 0.0;
nBetter := 0;

rBeta := LIMIT(0.0, rLoadFactor, DL_BMAX);

// 段 2｜年损耗电费
rAnn1 := (rP0W1 + rBeta * rBeta * rPkW1) * rHoursY / DL_1000 * rPriceKwh;
rAnn2 := (rP0W2 + rBeta * rBeta * rPkW2) * rHoursY / DL_1000 * rPriceKwh;

// 段 3｜折现系数（等比级数闭式；折现率 ≈ 0 时退化为简单相加）
rN := rYears;
IF rN < 1.0 THEN
    rN := 1.0;
END_IF;
IF rDiscount > DL_EPS THEN
    rQ := 1.0 / (1.0 + rDiscount);
    // Σ_{t=1..N} q^t = q(1-q^N)/(1-q)
    rKpv := rQ * (1.0 - EXPT(rQ, rN)) / (1.0 - rQ);
ELSE
    rKpv := rN;
END_IF;

// 段 4｜TOC 与结论
rToc1Yuan := rPrice1Yuan + rAnn1 * rKpv;
rToc2Yuan := rPrice2Yuan + rAnn2 * rKpv;
rDiffYuan := rToc1Yuan - rToc2Yuan;
IF rDiffYuan <= 0.0 THEN
    nBetter := 1;
ELSE
    nBetter := 2;
END_IF;

FC_DL_DistTransformerLossTocCalc := rDiffYuan;
END_FUNCTION
