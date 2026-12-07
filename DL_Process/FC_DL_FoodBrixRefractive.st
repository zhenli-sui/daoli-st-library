(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodBrixRefractive
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料·糖度
 * 功能 (Function)       :
 *   折光率→锤度（Brix）换算：ICUMSA 五次多项式在 20 °C 基准下拟合，
 *   不是线性 n−1.333 的粗算——线性式在 60 Brix 处会偏 1.2 Brix，糖浆配方直接跑偏。
 *   温度修正用线性系数（默认 −0.05 Brix/°C），只在 15~30 °C 有效；
 *   超出该区间返回 FALSE 而不是硬算，因为折光仪在高温端的温度系数本身是曲的。
 *   输出同时给未修正值，便于判断是温度问题还是料液问题。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 12693（乳制品良好生产规范）、GB 4789（微生物检验）、GB 14881（食品生产通用卫生规范）、3-A Sanitary Standards（美国乳品卫生标准）、EHEDG Guideline Doc.8/20（无菌灌装与清洗）、ISO 22000 / HACCP、ICUMSA GS4/3-13（折光锤度换算）、GB/T 18455 与 GB 50072（冷库与工艺管道）；ICUMSA GS4/3-13（1994）折光锤度表、GB/T 317（白砂糖）、ISO 2173（果蔬制品可溶性固形物）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；折光率 <1.30 或 >1.52、温度超出 15~30 °C 返回 FALSE
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fRi20         : REAL                     ｜ 折光率（仪器读数，折射率无量纲）
// [IN  ] fTempC        : REAL                     ｜ 样品温度 °C（15~30）
// [IN  ] fTempCoef     : REAL                     ｜ 温度系数 Brix/°C（典型 −0.05）
// [OUT ] fBrixRaw      : REAL                     ｜ 未做温度修正的锤度
// [OUT ] fBrix         : REAL                     ｜ 修正后锤度
// 计算口径 / formula: Bx = 五次多项式(nD)；Bx_corr = Bx_raw + k×(T−20)
// 调用示例 / usage:
//   bOk := FC_DL_FoodBrixRefractive(fRi20 := 1.3478, fTempC := 26.0,
//            fTempCoef := -0.05, fBrixRaw => fRaw, fBrix => fBx);
//   // 1.3478 → 9.97 Brix；26 °C 修正 −0.30 → 9.67 Brix
//   // 同一罐料若忽略温度修正，配方糖量会多算 0.3 Brix（约 3 kg/t）
// 扫描周期 / scan:  每周期或每罐检测一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodBrixRefractive : BOOL
VAR_INPUT
    fRi20          : REAL;
    fTempC         : REAL;
    fTempCoef      : REAL;
END_VAR
VAR_OUTPUT
    fBrixRaw       : REAL;
    fBrix          : REAL;
END_VAR
VAR
    n              : REAL;
    fB             : REAL;
END_VAR
FC_DL_FoodBrixRefractive := FALSE;
fBrixRaw := 0.0; fBrix := 0.0;

// 段 1｜输入域：折光率与温度都必须在仪表可信带内
IF (fRi20 < 1.30) OR (fRi20 > 1.52) THEN
    RETURN;
END_IF;
IF (fTempC < 15.0) OR (fTempC > 30.0) THEN
    RETURN;
END_IF;

// 段 2｜ICUMSA 五次多项式（Horner 展开，减少乘法次数）
n := fRi20;
fB := 11758.74;
fB := (fB * n - 88885.21) * n + 270177.93;
fB := (fB * n - 413145.80) * n + 318417.95;
fB := fB * n - 99127.4536;
IF fB < 0.0 THEN
    fB := 0.0;
END_IF;
IF fB > 95.0 THEN
    fB := 95.0;
END_IF;
fBrixRaw := fB;

// 段 3｜温度修正：线性，仅在 15~30 °C 内可信
fBrix := fB + fTempCoef * (fTempC - 20.0);
IF fBrix < 0.0 THEN
    fBrix := 0.0;
END_IF;
FC_DL_FoodBrixRefractive := TRUE;
END_FUNCTION
