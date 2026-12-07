(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodFillerValveBalance
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料·灌装阀
 * 功能 (Function)       :
 *   多阀灌装均衡性：24 阀计数做均值/标准差/变异系数，超 3σ 的阀判离群。
 *   为什么用 Cv 而不是极差：极差只看两端，一个阀堵一半时极差不一定大，
 *   而 Cv 对整体分布敏感，乳品线经验阈值 Cv > 1.5% 就该查阀。
 *   离群阀给出索引，直接对应阀号，维修工不用再数。
 *   计数样本少于 3 个阀或总量为 0 时返回 FALSE——单阀线无均衡可言。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 12693（乳制品良好生产规范）、GB 4789（微生物检验）、GB 14881（食品生产通用卫生规范）、3-A Sanitary Standards（美国乳品卫生标准）、EHEDG Guideline Doc.8/20（无菌灌装与清洗）、ISO 22000 / HACCP、ICUMSA GS4/3-13（折光锤度换算）、GB/T 18455 与 GB 50072（冷库与工艺管道）；GB/T 19001（质量管理体系）、灌装阀流量一致性（3-A 实践）、SPC 变异系数判据（Cv = σ/μ）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；nValves 越界或总计数为 0 返回 FALSE；离群按 3σ 单侧
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nValves       : INT                      ｜ 阀数 3..24
// [IN  ] aCount        : ARRAY[0..23] OF INT      ｜ 各阀累计灌装数
// [IN  ] fCvLimit      : REAL                     ｜ 变异系数上限 %（典型 1.5）
// [OUT ] fMean         : REAL                     ｜ 均值 瓶/阀
// [OUT ] fSigma        : REAL                     ｜ 样本标准差
// [OUT ] fCv           : REAL                     ｜ 变异系数 %
// [OUT ] nOutlier      : INT                      ｜ 低于 μ−3σ 的阀数
// [OUT ] nWorstIdx     : INT                      ｜ 计数最低阀索引（0 基）
// 计算口径 / formula: μ=Σc/n；σ=√(Σ(c−μ)²/(n−1))；Cv=σ/μ×100；outlier: c < μ−3σ
// 调用示例 / usage:
//   bOk := FC_DL_FoodFillerValveBalance(nValves := 24, aCount := aCnt,
//            fCvLimit := 1.5, fMean => fM, fSigma => fS, fCv => fCv,
//            nOutlier => nOut, nWorstIdx => nIdx);
//   // 24 阀均值 4160、σ=71 → Cv = 1.71% > 1.5% → 超限；最低阀 3,940（μ−3σ=3,947）判离群
// 扫描周期 / scan:  每班或每万瓶统计一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodFillerValveBalance : BOOL
VAR_INPUT
    nValves        : INT;
    aCount         : ARRAY[0..23] OF INT;
    fCvLimit       : REAL;
END_VAR
VAR_OUTPUT
    fMean          : REAL;
    fSigma         : REAL;
    fCv            : REAL;
    nOutlier       : INT;
    nWorstIdx      : INT;
END_VAR
VAR
    i              : INT;
    fSum           : REAL;
    fVar           : REAL;
    fMin           : REAL;
    nMinIdx        : INT;
    nOut           : INT;
END_VAR
FC_DL_FoodFillerValveBalance := FALSE;
fMean := 0.0; fSigma := 0.0; fCv := 0.0; nOutlier := 0; nWorstIdx := -1;

// 段 1｜输入域
IF (nValves < 3) OR (nValves > 24) THEN
    RETURN;
END_IF;
IF (fCvLimit <= 0.0) OR (fCvLimit > 50.0) THEN
    RETURN;
END_IF;

// 段 2｜均值与最小阀
fSum := 0.0;
fMin := 1.0E9;
nMinIdx := -1;
FOR i := 0 TO nValves - 1 DO
    IF aCount[i] < 0 THEN
        RETURN;
    END_IF;
    fSum := fSum + INT_TO_REAL(aCount[i]);
    IF INT_TO_REAL(aCount[i]) < fMin THEN
        fMin := INT_TO_REAL(aCount[i]);
        nMinIdx := i;
    END_IF;
END_FOR;
IF fSum <= 0.0 THEN
    RETURN;
END_IF;
fMean := fSum / INT_TO_REAL(nValves);

// 段 3｜样本标准差与变异系数
fVar := 0.0;
FOR i := 0 TO nValves - 1 DO
    fVar := fVar + (INT_TO_REAL(aCount[i]) - fMean) * (INT_TO_REAL(aCount[i]) - fMean);
END_FOR;
fSigma := SQRT(fVar / INT_TO_REAL(nValves - 1));
fCv := fSigma / fMean * 100.0;

// 段 4｜单侧 3σ 离群：只关心灌得少的阀（堵、漏、缺瓶）
nOut := 0;
FOR i := 0 TO nValves - 1 DO
    IF INT_TO_REAL(aCount[i]) < (fMean - 3.0 * fSigma) THEN
        nOut := nOut + 1;
    END_IF;
END_FOR;
nOutlier := nOut;
nWorstIdx := nMinIdx;
FC_DL_FoodFillerValveBalance := TRUE;
END_FUNCTION
