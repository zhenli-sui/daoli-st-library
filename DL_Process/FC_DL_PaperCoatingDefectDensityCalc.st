(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperCoatingDefectDensityCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（涂布与整饰 / 质量判定）
 * 功能 (Function)       : 涂布面缺陷密度与加权缺陷分。表面检测系统给出的原始数据
 *                         是四类计数：针孔（漏涂）、条痕、斑点（涂料团/杂质）、
 *                         划伤。四类对下游的影响差别很大——一条贯穿条痕可能整卷
 *                         降等，几十个针孔只是印刷时偶发白点，所以"总个数"不能
 *                         直接当质量指标，必须加权；但加权又不能取代密度，因为
 *                         幅宽 6 米的母卷天然比 1.6 米的小卷缺陷多。
 *                         所以本件同时输出两个口径：每平方米缺陷个数（客观密度，
 *                         用于与客户 AQL 比对）与每平方米加权缺陷分（工艺改进
 *                         排序用，权值为本厂标定）。两个口径分别判级，取严的
 *                         那个作为最终等级——只用密度会把"一条致命条痕"判合格，
 *                         只用加权分又会让"大卷正常的多针孔"超限。
 *                         面积必须是由检测系统覆盖的真实面积（幅宽×长度），
 *                         不是母卷名义面积；用名义面积会把边部未检区域算进来，
 *                         密度系统性偏低。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《涂布加工纸》涂布缺陷分类与
 *                         成品验收（AQL 抽样）、GB/T 451.2 纸与纸板定量与面积口径；
 *                         双口径判级与权值为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 缺陷个数，面积 m²，密度 个/m²，加权分 分/m²。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nPinhole     : INT  ｜ 针孔（漏涂）个数
// [IN   ] nStreak      : INT  ｜ 条痕个数
// [IN   ] nSpot        : INT  ｜ 斑点数
// [IN   ] nScratch     : INT  ｜ 划伤个数
// [IN   ] rAreaM2      : REAL ｜ 实际检测覆盖面积 m²
// [IN   ] rAqlPerM2    : REAL ｜ 客户 AQL 折算的密度上限 个/m²
// [OUT  ] nTotal       : INT  ｜ 缺陷总个数
// [OUT  ] rDensityPerM2: REAL ｜ 缺陷密度 个/m²
// [OUT  ] rScorePerM2  : REAL ｜ 加权缺陷分 分/m²
// [OUT  ] nWorstType   : INT  ｜ 加权分最高的类别（1 针孔 2 条痕 3 斑点 4 划伤）
// [OUT  ] nLevel       : INT  ｜ 0 合格 1 接近上限 2 超限或入参非法
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 加权分 分/m² : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   总个数 = 四类之和；密度 = 总个数/面积
//   加权分 = (针孔×1 + 条痕×4 + 斑点×1 + 划伤×2)/面积（权值为本厂标定）
//   两级判级：密度超上限或加权分超 4×AQL 均判 2 级，任一接近上限判 1 级
// 调用示例 / usage:
//   rS := FC_DL_PaperCoatingDefectDensityCalc(nPinhole := 42, nStreak := 2, nSpot := 15,
//           nScratch := 3, rAreaM2 := 12500.0, rAqlPerM2 := 0.02,
//           nTotal => nTt, rDensityPerM2 => rDn, rScorePerM2 => rSc,
//           nWorstType => nWt, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每卷/每班结算；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  计数用 INT，避开 DINT 溢出口径差异
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperCoatingDefectDensityCalc : REAL
VAR_INPUT
    nPinhole  : INT;    // 针孔个数 [ea] / Pinhole count [ea]
    nStreak   : INT;    // 条痕个数 [ea] / Streak count [ea]
    nSpot     : INT;    // 斑点个数 [ea] / Spot count [ea]
    nScratch  : INT;    // 划伤个数 [ea] / Scratch count [ea]
    rAreaM2   : REAL;   // 检测面积 [m2] / Inspected area [m2]
    rAqlPerM2 : REAL;   // AQL 密度上限 [1/m2] / AQL density limit [1/m2]
END_VAR
VAR_OUTPUT
    nTotal        : INT;    // 总个数 [ea] / Total count [ea]
    rDensityPerM2 : REAL;   // 密度 [1/m2] / Density [1/m2]
    rScorePerM2   : REAL;   // 加权分 [1/m2] / Weighted score [1/m2]
    nWorstType    : INT;    // 最严重类别 / Worst category
    nLevel        : INT;    // 等级 / Level
    bBad          : BOOL;   // 非法 / Bad
END_VAR
VAR
    rScore  : REAL;   // 加权总分 [-] / Weighted total
    rS1     : REAL;   // 针孔贡献 [-] / Pinhole contribution
    rS2     : REAL;   // 条痕贡献 [-] / Streak contribution
    rS3     : REAL;   // 斑点贡献 [-] / Spot contribution
    rS4     : REAL;   // 划伤贡献 [-] / Scratch contribution
    rMaxS   : REAL;   // 最大贡献 [-] / Max contribution
    rDens   : REAL;   // 密度临时 [-] / Density temp
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_NEAR  : REAL := 0.8;      // 接近限值系数 [-] / Near-limit factor
    DL_SC_MUL: REAL := 4.0;      // 加权分上限倍数 [-] / Score limit multiplier
    DL_W1    : REAL := 1.0;      // 针孔权 [-] / Pinhole weight
    DL_W2    : REAL := 4.0;      // 条痕权 [-] / Streak weight
    DL_W3    : REAL := 1.0;      // 斑点权 [-] / Spot weight
    DL_W4    : REAL := 2.0;      // 划伤权 [-] / Scratch weight
END_VAR

// 段 1｜预置
FC_DL_PaperCoatingDefectDensityCalc := -1.0;
nTotal := 0;
rDensityPerM2 := 0.0;
rScorePerM2 := 0.0;
nWorstType := 0;
nLevel := 0;
bBad := FALSE;
rScore := 0.0;
rS1 := 0.0;
rS2 := 0.0;
rS3 := 0.0;
rS4 := 0.0;
rMaxS := 0.0;
rDens := 0.0;

// 段 2｜非有限拦截
IF NOT (rAreaM2 > -DL_BIG AND rAreaM2 < DL_BIG)
   OR NOT (rAqlPerM2 > -DL_BIG AND rAqlPerM2 < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸：面积必须为正；四类计数不得为负
IF rAreaM2 <= DL_EPS THEN
    bBad := TRUE;   // 无检测面积，密度无分母
    nLevel := 2;
    RETURN;
END_IF;
IF (nPinhole < 0) OR (nStreak < 0) OR (nSpot < 0) OR (nScratch < 0) THEN
    bBad := TRUE;   // 负计数即检测系统输出错
    nLevel := 2;
    RETURN;
END_IF;
IF rAqlPerM2 <= 0.0 THEN
    bBad := TRUE;   // AQL 为 0 意味着零容忍，不能用作密度阈值
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜总个数与密度
nTotal := nPinhole + nStreak + nSpot + nScratch;
rDensityPerM2 := INT_TO_REAL(nTotal) / rAreaM2;

// 段 5｜加权分与最严重类别
rS1 := INT_TO_REAL(nPinhole) * DL_W1;
rS2 := INT_TO_REAL(nStreak) * DL_W2;
rS3 := INT_TO_REAL(nSpot) * DL_W3;
rS4 := INT_TO_REAL(nScratch) * DL_W4;
rScore := rS1 + rS2 + rS3 + rS4;
rScorePerM2 := rScore / rAreaM2;

nWorstType := 1;
rMaxS := rS1;
IF rS2 > rMaxS THEN
    rMaxS := rS2;
    nWorstType := 2;
END_IF;
IF rS3 > rMaxS THEN
    rMaxS := rS3;
    nWorstType := 3;
END_IF;
IF rS4 > rMaxS THEN
    rMaxS := rS4;
    nWorstType := 4;
END_IF;
IF rScore <= 0.0 THEN
    nWorstType := 0;   // 无缺陷时不报"最严重类别"，避免报表出现假类别
END_IF;

// 段 6｜双口径判级（取严）
IF rDensityPerM2 > rAqlPerM2 THEN
    nLevel := 2;
ELSIF rDensityPerM2 > rAqlPerM2 * DL_NEAR THEN
    nLevel := 1;
END_IF;
IF rScorePerM2 > rAqlPerM2 * DL_SC_MUL THEN
    nLevel := 2;
ELSIF (rScorePerM2 > rAqlPerM2 * DL_SC_MUL * DL_NEAR) AND (nLevel < 1) THEN
    nLevel := 1;
END_IF;

FC_DL_PaperCoatingDefectDensityCalc := rScorePerM2;
END_FUNCTION
