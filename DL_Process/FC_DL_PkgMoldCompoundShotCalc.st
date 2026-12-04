(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PkgMoldCompoundShotCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体后道封测
 * 功能 (Function)       :
 *   塑封（molding）料饼重量与模腔充填核算。
 *   ① 料饼重量必须包含「流道 + 浇口 + 料筒残料」，只按模腔体积算会少 30~60%：
 *      多腔模具的流道体积常与腔体体积同量级，这是首件调试最常返工的一项；
 *   ② 充填率判定用的是「腔体体积 ÷ 实际注入体积」，不是重量比——
 *      塑封料密度随预热温度变化 1~3%，用重量比会把欠注判成合格；
 *   ③ 每模料饼数由料筒数决定，单饼超重会导致排气不良（气孔），
 *      因此输出单饼重量供压机参数设定，而不是只给总重。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《半导体封装工艺手册》第 8 章
 *                         （传递模塑与料饼设计）；J-STD-035（塑封料吸湿与气孔）；
 *                         环氧模塑料密度 1.8~2.0 g/cm³ 见供应商 datasheet 通则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 体积 mm³、密度 g/cm³、重量 g
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rCavityVolMm3 : REAL ｜ 单腔体积 mm³（含芯片与引线框架占位后的净空）
// [IN ] nCavityCount  : INT  ｜ 模腔数
// [IN ] rRunnerVolMm3 : REAL ｜ 流道+浇口+料筒残料体积 mm³
// [IN ] rDensityGcm3  : REAL ｜ 塑封料密度 g/cm³（预热后实测）
// [IN ] rScrapRatio   : REAL ｜ 工艺损耗比例（飞边/残料，5%~15%）
// [IN ] nPotCount     : INT ｜ 料筒（料饼）数
// [OUT] rShotGram     : REAL ｜ 总投料重量 g
// [OUT] rPerPotGram   : REAL ｜ 单饼重量 g
// [OUT] rFillRatio    : REAL ｜ 充填率 %（腔体/总注入体积）
// [OUT] bUnderFill    : BOOL ｜ 充填率 < 95%（欠注风险）
// [OUT] bBad          : BOOL ｜ 入参非法
// [RET] 可用          : BOOL（非 bBad）
// 计算口径 / formula: V = cav*n + runner；W = V/1000*rho*(1+scrap)；fill = cav*n/V
// 调用示例 / usage:
//   bOk := FC_DL_PkgMoldCompoundShotCalc(rCavityVolMm3 := 320.0, nCavityCount := 8,
//            rRunnerVolMm3 := 2100.0, rDensityGcm3 := 1.9, rScrapRatio := 0.08,
//            nPotCount := 2, rShotGram => rW, rPerPotGram => rWp,
//            rFillRatio => rFr, bUnderFill => bUf, bBad => bB);
// 扫描周期 / scan:  换模具/换料号时算一次；首件确认时复核
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PkgMoldCompoundShotCalc : BOOL
VAR_INPUT
    rCavityVolMm3 : REAL;   // 单腔体积 / Cavity volume
    nCavityCount  : INT;    // 腔数 / Cavity count
    rRunnerVolMm3 : REAL;   // 流道体积 / Runner volume
    rDensityGcm3  : REAL;   // 密度 / Density
    rScrapRatio   : REAL;   // 损耗比例 / Scrap ratio
    nPotCount     : INT;    // 料筒数 / Pot count
END_VAR
VAR_OUTPUT
    rShotGram   : REAL;   // 总重 / Total shot weight
    rPerPotGram : REAL;   // 单饼 / Per-pot weight
    rFillRatio  : REAL;   // 充填率 / Fill ratio
    bUnderFill  : BOOL;   // 欠注 / Under fill
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rCavTotal : REAL;     // 腔体总体积 / Total cavity volume
    rVolTotal : REAL;     // 含流道总体积 / Total volume
    rVolCm3   : REAL;     // 换算到 cm³ / Volume in cm³
END_VAR
VAR CONSTANT
    DL_MM3_CM3 : REAL := 0.001;   // mm³ → cm³
    DL_PCT     : REAL := 100.0;
    DL_FILL_MIN : REAL := 95.0;   // 充填率下限
END_VAR

FC_DL_PkgMoldCompoundShotCalc := FALSE;
rShotGram := 0.0; rPerPotGram := 0.0; rFillRatio := 0.0;
bUnderFill := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (rCavityVolMm3 <= 0.0) OR (nCavityCount < 1) OR (rRunnerVolMm3 < 0.0) OR
   (rDensityGcm3 <= 0.0) OR (rScrapRatio < 0.0) OR (rScrapRatio > 1.0) OR
   (nPotCount < 1) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜体积：腔体 + 流道
rCavTotal := rCavityVolMm3 * INT_TO_REAL(nCavityCount);
rVolTotal := rCavTotal + rRunnerVolMm3;
IF rVolTotal <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜重量：mm³ → cm³ → g，再叠加损耗
rVolCm3 := rVolTotal * DL_MM3_CM3;
rShotGram := rVolCm3 * rDensityGcm3 * (1.0 + rScrapRatio);
rPerPotGram := rShotGram / INT_TO_REAL(nPotCount);

// 段 4｜充填率（体积口径，不用重量比）
rFillRatio := rCavTotal * DL_PCT / rVolTotal;
bUnderFill := (rFillRatio < DL_FILL_MIN);

FC_DL_PkgMoldCompoundShotCalc := TRUE;
END_FUNCTION
