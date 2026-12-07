(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodCo2SolubilityVol
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料·碳酸化
 * 功能 (Function)       :
 *   CO2 溶解度与碳酸化倍数：亨利定律 c = p·H(T)，H 按 Arrhenius 随温度衰减。
 *   输出用“倍容积”（vol/vol）而不是 g/L，因为灌装线在线检测与配方单都用倍数，
 *   g/L 只在核算 CO2 消耗时用，所以两个都给、由调用方取。
 *   H 的温度敏感性用活化能形式 exp(−K(1/T−1/298.15))，K 由调用方给（饮料 2400 K），
 *   这样换产品只改一个参数，不用改代码。
 *   温度取绝对温标，低于 0 °C 或高于 45 °C 直接判越界——碳酸化在这个区间外无工程意义。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 12693（乳制品良好生产规范）、GB 4789（微生物检验）、GB 14881（食品生产通用卫生规范）、3-A Sanitary Standards（美国乳品卫生标准）、EHEDG Guideline Doc.8/20（无菌灌装与清洗）、ISO 22000 / HACCP、ICUMSA GS4/3-13（折光锤度换算）、GB/T 18455 与 GB 50072（冷库与工艺管道）；亨利定律与 CO2 水溶液溶解度（IUPAC Solubility Data Series Vol.62）、GB/T 10792（碳酸饮料）、ASBC 碳酸化测定法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；压力 ≤0 或温度越界返回 FALSE；输出倍容积按 1.977 g/L 折算
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPress_bar    : REAL                     ｜ CO2 分压 bar（绝压，扣水蒸气分压后）
// [IN  ] fTempC        : REAL                     ｜ 料液温度 °C（0~45）
// [IN  ] fH25          : REAL                     ｜ 25 °C 亨利常数 mol/(L·bar)（饮料 0.034）
// [IN  ] fExpK         : REAL                     ｜ 温度敏感系数 K（典型 2400）
// [OUT ] fGpl          : REAL                     ｜ 溶解 CO2 g/L
// [OUT ] fVolumes      : REAL                     ｜ 碳酸化倍数 vol/vol
// [OUT ] bLowCarbonation : BOOL                     ｜ 低于 2.2 倍（常规碳酸饮料下限）
// 计算口径 / formula: H(T)=H25×exp(+K×(1/T−1/298.15))；c=p×H；g/L=c×44.01；vol=(g/L)/1.977
// 调用示例 / usage:
//   bOk := FC_DL_FoodCo2SolubilityVol(fPress_bar := 3.2, fTempC := 4.0,
//            fH25 := 0.034, fExpK := 2400.0, fGpl => fG,
//            fVolumes => fVol, bLowCarbonation => bLow);
//   // T=277.15 K：H = 0.034×exp(2400×(1/277.15−1/298.15)) = 0.0626 mol/(L·bar)
//   // c = 3.2×0.0626 = 0.200 mol/L → 8.82 g/L → 4.46 倍（汽水常规 3.5~4.5，属正常带）
// 扫描周期 / scan:  每周期或每次在线检测调用；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodCo2SolubilityVol : BOOL
VAR_INPUT
    fPress_bar     : REAL;
    fTempC         : REAL;
    fH25           : REAL;
    fExpK          : REAL;
END_VAR
VAR_OUTPUT
    fGpl           : REAL;
    fVolumes       : REAL;
    bLowCarbonation : BOOL;
END_VAR
VAR
    fTk            : REAL;
    fH             : REAL;
    fC             : REAL;
END_VAR
FC_DL_FoodCo2SolubilityVol := FALSE;
fGpl := 0.0; fVolumes := 0.0; bLowCarbonation := FALSE;

// 段 1｜输入域：分压为正、温度在碳酸化工程带内
IF (fPress_bar <= 0.0) OR (fPress_bar > 15.0) THEN
    RETURN;
END_IF;
IF (fTempC < 0.0) OR (fTempC > 45.0) THEN
    RETURN;
END_IF;
IF (fH25 <= 0.0) OR (fExpK < 0.0) THEN
    RETURN;
END_IF;

// 段 2｜亨利常数随温度衰减（Arrhenius 形式，基准 298.15 K）
fTk := fTempC + 273.15;
fH := fH25 * EXP(fExpK * (1.0 / fTk - 1.0 / 298.15));   // 温度降低溶解度升高：指数取正

// 段 3｜浓度与倍容积
fC := fPress_bar * fH;
fGpl := fC * 44.01;
fVolumes := fGpl / 1.977;

// 段 4｜低碳酸化标记（2.2 倍为常规碳酸饮料工艺下限）
IF fVolumes < 2.2 THEN
    bLowCarbonation := TRUE;
END_IF;
FC_DL_FoodCo2SolubilityVol := TRUE;
END_FUNCTION
