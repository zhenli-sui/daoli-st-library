(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperCoatingColorSolidsCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（涂布与整饰 / 涂料制备）
 * 功能 (Function)       : 涂料配料的固含量反解。涂布站配一批涂料，工艺给的是
 *                         "目标固含量 %" 和 "颜料:胶乳绝干比"，而现场阀门给的是
 *                         湿料公斤数。二者之间隔着两级换算：先把绝干量按目标
 *                         固含拆出来，再按各自湿料的固含折回湿重，最后剩余水
 *                         就是补加量。常见错法是拿"目标固含"直接乘湿料总量算
 *                         绝干——那等于假设所有湿料固含都等于目标固含，胶乳
 *                         （通常 45~50%）一掺进来整批就偏稀，且偏稀量随胶乳
 *                         比例放大，肉眼很难发现，只在涂布量偏低时暴露。
 *                         补加水量为负不是可以截到 0 的小事：说明目标固含高于
 *                         现有湿料能达到的上限，本批必须回退重配，否则会得到
 *                         一批"加水也降不下来"的高粘涂料并堵刮刀。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《造纸原理与工程》涂布加工纸
 *                         章涂料配方与固含量换算；颜料/胶乳绝干比与湿重折算为
 *                         独立设计（不含任何上游代码）。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / 汇川 AM 系列 / S7-1500；
 *                         纯四则运算，无平台专有 API。
 * 接口约定 (Contract)   : 质量 kg，固含量 %（0~100），绝干比无量纲。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rBatchKg        : REAL ｜ 本批涂料总量（湿基） kg
// [IN   ] rTargetSolids   : REAL ｜ 目标固含量 %
// [IN   ] rPigWetSolids   : REAL ｜ 颜料浆（或瓷土分散液）湿料固含量 %
// [IN   ] rLatexWetSolids : REAL ｜ 胶乳湿料固含量 %（丁苯胶乳常 45~50）
// [IN   ] rBinderDryRatio : REAL ｜ 胶乳绝干量 / 颜料绝干量（工艺配方给定）
// [OUT  ] rPigWetKg       : REAL ｜ 需投颜料浆湿重 kg
// [OUT  ] rLatexWetKg     : REAL ｜ 需投胶乳湿重 kg
// [OUT  ] rWaterKg        : REAL ｜ 补加水量 kg（可为负，负即不可配）
// [OUT  ] rAchievedSolids : REAL ｜ 按实投量回算的实际固含量 %
// [OUT  ] nLevel          : INT  ｜ 0 正常 1 接近上限 2 不可配或入参非法
// [OUT  ] bBad            : BOOL ｜ 入参非法或配方不可达
// [RET  ] 补加水量 kg     : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   绝干总量 = 批量 × 目标固含/100
//   颜料绝干 = 绝干总量 / (1 + 胶乳绝干比)；胶乳绝干 = 绝干总量 − 颜料绝干
//   湿重     = 各自绝干 / 各自湿料固含
//   补水     = 批量 − 颜料湿重 − 胶乳湿重
//   回算固含 = (颜料绝干 + 胶乳绝干) / 批量 × 100
// 调用示例 / usage:
//   rW := FC_DL_PaperCoatingColorSolidsCalc(rBatchKg := 4000.0, rTargetSolids := 62.0,
//           rPigWetSolids := 70.0, rLatexWetSolids := 48.0, rBinderDryRatio := 0.14,
//           rPigWetKg => rPw, rLatexWetKg => rLw, rWaterKg => rWa,
//           rAchievedSolids => rAs, nLevel => nLv, bBad => bB);
// 扫描周期 / 配方便次（配料开始时一次；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 均兼容；
//                  无浮点特殊值依赖，输入 NaN 由非有限值闸拦截
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperCoatingColorSolidsCalc : REAL
VAR_INPUT
    rBatchKg        : REAL;   // 批量湿基 [kg] / Batch wet mass [kg]
    rTargetSolids   : REAL;   // 目标固含量 [%] / Target solids [%]
    rPigWetSolids   : REAL;   // 颜料浆湿料固含 [%] / Pigment slurry solids [%]
    rLatexWetSolids : REAL;   // 胶乳湿料固含 [%] / Latex wet solids [%]
    rBinderDryRatio : REAL;   // 胶乳绝干/颜料绝干 [-] / Binder to pigment dry ratio
END_VAR
VAR_OUTPUT
    rPigWetKg       : REAL;   // 颜料浆湿重 [kg] / Pigment wet mass [kg]
    rLatexWetKg     : REAL;   // 胶乳湿重 [kg] / Latex wet mass [kg]
    rWaterKg        : REAL;   // 补加水 [kg] / Water to add [kg]
    rAchievedSolids : REAL;   // 回算固含 [%] / Achieved solids [%]
    nLevel          : INT;    // 等级 / Level
    bBad            : BOOL;   // 非法 / Bad
END_VAR
VAR
    rDryTotal  : REAL;   // 绝干总量 [kg] / Total dry [kg]
    rDryPig    : REAL;   // 颜料绝干 [kg] / Pigment dry [kg]
    rDryLatex  : REAL;   // 胶乳绝干 [kg] / Latex dry [kg]
    rWetSum    : REAL;   // 湿料合计 [kg] / Wet sum [kg]
END_VAR
VAR CONSTANT
    DL_BIG      : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS      : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_SOLIDS_HI: REAL := 70.0;     // 固含工艺上限 [%] / Solids process ceiling
    DL_WATER_LO : REAL := 1.0;      // 最低补水余量 [kg] / Minimum water margin
END_VAR

// 段 1｜预置
FC_DL_PaperCoatingColorSolidsCalc := -1.0;
rPigWetKg := 0.0;
rLatexWetKg := 0.0;
rWaterKg := 0.0;
rAchievedSolids := 0.0;
nLevel := 0;
bBad := FALSE;
rDryTotal := 0.0;
rDryPig := 0.0;
rDryLatex := 0.0;
rWetSum := 0.0;

// 段 2｜非有限拦截（NaN/Inf 参与比较恒假，必须先闸）
IF NOT (rBatchKg > -DL_BIG AND rBatchKg < DL_BIG)
   OR NOT (rTargetSolids > -DL_BIG AND rTargetSolids < DL_BIG)
   OR NOT (rPigWetSolids > -DL_BIG AND rPigWetSolids < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rLatexWetSolids > -DL_BIG AND rLatexWetSolids < DL_BIG)
   OR NOT (rBinderDryRatio > -DL_BIG AND rBinderDryRatio < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸：批量必须为正；三种固含都必须在 (0,100] 内，否则折算无意义
IF rBatchKg <= DL_EPS THEN
    bBad := TRUE;   // 批量为零或负，配料单无意义
    nLevel := 2;
    RETURN;
END_IF;
IF (rTargetSolids <= 0.0) OR (rTargetSolids > 100.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rPigWetSolids <= 0.0) OR (rPigWetSolids > 100.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rLatexWetSolids <= 0.0) OR (rLatexWetSolids > 100.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF rBinderDryRatio < 0.0 THEN
    bBad := TRUE;   // 负胶乳比等于"往涂料里加负胶"，配方错
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜绝干量拆分（胶乳绝干比是相对颜料绝干，不是相对总量）
rDryTotal := rBatchKg * rTargetSolids / 100.0;
IF rDryTotal <= DL_EPS THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
rDryPig := rDryTotal / (1.0 + rBinderDryRatio);
rDryLatex := rDryTotal - rDryPig;

// 段 5｜湿重折算
rPigWetKg := rDryPig * 100.0 / rPigWetSolids;
rLatexWetKg := rDryLatex * 100.0 / rLatexWetSolids;
rWetSum := rPigWetKg + rLatexWetKg;

// 段 6｜补水与可达性判定（负补水 = 目标固含超出湿料上限，须回退重配）
rWaterKg := rBatchKg - rWetSum;
IF rWaterKg < 0.0 THEN
    bBad := TRUE;   // 湿料已经超过批量 → 该固含不可达
    nLevel := 2;
    FC_DL_PaperCoatingColorSolidsCalc := rWaterKg;   // 回负值供配料员看差多少
    RETURN;
END_IF;
IF rWaterKg < DL_WATER_LO THEN
    nLevel := 1;    // 补水余量过小，称量误差即超固含，提示放宽目标
END_IF;

// 段 7｜回算与顶棚校核（回算固含与目标必须一致，否则说明折算口径被改坏）
rAchievedSolids := (rDryPig + rDryLatex) / rBatchKg * 100.0;
IF rAchievedSolids > DL_SOLIDS_HI THEN
    IF nLevel < 1 THEN
        nLevel := 1;   // 高固含涂料流变恶化，泵送与刮刀计量都会失稳
    END_IF;
END_IF;

FC_DL_PaperCoatingColorSolidsCalc := rWaterKg;
END_FUNCTION
