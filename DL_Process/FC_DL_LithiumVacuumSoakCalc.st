(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumVacuumSoakCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电（电芯装配 / 真空静置）
 * 功能 (Function)       : 真空静置（浸润）所需时间估算与实际充裕度判定。注液后
 *                         电解液要把三层孔隙全部灌满，这是纯扩散过程，所需时间
 *                         近似与"浸润路径长度的平方"成正比——所以卷芯厚度从
 *                         12 mm 增到 20 mm，浸润时间不是涨 1.7 倍而是涨约 2.2 倍。
 *                         按厚度线性折算，是这一工序最典型的错法，代价是大电芯
 *                         静置不足、化成时局部干区析锂，而小电芯又白等几小时。
 *                         真空度影响的是"孔隙内残气被抽走的程度"：压力越低，
 *                         气泡越容易被抽出，浸润越快，但收益是平方根关系
 *                         （再降压一半只快 1.4 倍），所以靠无限抽真空提速并不
 *                         划算，且低压长时间会加速溶剂挥发、改变电解液配比。
 *                         本件用 t ∝ 厚度^1.5（介于线性与平方之间的工程折中，
 *                         由标定基准点锚定）与 √(常压/实际压力) 两个修正，
 *                         输出"所需时长"与"实际/所需"的充裕率。
 *                         充裕率低于 1 判 2 级（浸润不足），1.0~1.1 判 1 级
 *                         （无富余，温度或真空波动即不足）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《锂离子电池制造工艺》
 *                         注液浸润与真空静置章、多孔介质毛细浸润时间标度；
 *                         厚度 1.5 次幂与压力平方根修正为独立设计（需按厂内
 *                         标定点回归，本件只用其做相对判定）。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；用 SQRT/EXPT 标准内建。
 * 接口约定 (Contract)   : 厚度 mm，时间 min，压力 kPa（绝压）。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rStackThkMm   : REAL ｜ 卷芯厚度 mm（浸润路径代表长度）
// [IN   ] rRefThkMm     : REAL ｜ 标定时的卷芯厚度 mm
// [IN   ] rBaseSoakMin  : REAL ｜ 标定厚度下的基准静置时长 min
// [IN   ] rVacuumKpa    : REAL ｜ 实际真空度 kPa（绝压，越小越真空）
// [IN   ] rAtmKpa       : REAL ｜ 当地大气压 kPa（常 101.3）
// [IN   ] rActualSoakMin: REAL ｜ 实际静置时长 min
// [OUT  ] rNeedMin      : REAL ｜ 所需静置时长 min
// [OUT  ] rRatioPct     : REAL ｜ 充裕率 %（实际/所需）
// [OUT  ] nLevel        : INT  ｜ 0 充裕 1 无富余 2 不足或入参非法
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 充裕率 %      : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   厚度因子 = (厚度/基准厚度)^1.5
//   真空因子 = √(大气压/实际绝压)（下限 1.0，即真空不改善时的地板）
//   所需时长 = 基准时长 × 厚度因子 × 真空因子
// 调用示例 / usage:
//   rR := FC_DL_LithiumVacuumSoakCalc(rStackThkMm := 18.0, rRefThkMm := 12.0,
//           rBaseSoakMin := 240.0, rVacuumKpa := 30.0, rAtmKpa := 101.3,
//           rActualSoakMin := 600.0, rNeedMin => rNd, rRatioPct => rRp,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（60 s；静置是小时级过程，快刷无意义）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  EXPT/SQRT 为标准内建；系数为标定口径，非普适物理常数
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumVacuumSoakCalc : REAL
VAR_INPUT
    rStackThkMm    : REAL;   // 卷芯厚度 [mm] / Stack thickness [mm]
    rRefThkMm      : REAL;   // 基准厚度 [mm] / Reference thickness [mm]
    rBaseSoakMin   : REAL;   // 基准时长 [min] / Base soak time [min]
    rVacuumKpa     : REAL;   // 真空绝压 [kPa] / Vacuum absolute pressure [kPa]
    rAtmKpa        : REAL;   // 大气压 [kPa] / Atmospheric pressure [kPa]
    rActualSoakMin : REAL;   // 实际时长 [min] / Actual soak time [min]
END_VAR
VAR_OUTPUT
    rNeedMin  : REAL;   // 所需时长 [min] / Required time [min]
    rRatioPct : REAL;   // 充裕率 [%] / Sufficiency [%]
    nLevel    : INT;    // 等级 / Level
    bBad      : BOOL;   // 非法 / Bad
END_VAR
VAR
    rThkF  : REAL;   // 厚度因子 [-] / Thickness factor
    rVacF  : REAL;   // 真空因子 [-] / Vacuum factor
    rQ     : REAL;   // 厚度比 [-] / Thickness ratio
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_EXP   : REAL := 1.5;      // 厚度幂次 [-] / Thickness exponent
    DL_NEAR  : REAL := 1.1;      // 无富余阈值 [ratio] / Tight threshold
END_VAR

// 段 1｜预置
FC_DL_LithiumVacuumSoakCalc := -1.0;
rNeedMin := 0.0;
rRatioPct := 0.0;
nLevel := 0;
bBad := FALSE;
rThkF := 1.0;
rVacF := 1.0;
rQ := 1.0;

// 段 2｜非有限拦截
IF NOT (rStackThkMm > -DL_BIG AND rStackThkMm < DL_BIG)
   OR NOT (rRefThkMm > -DL_BIG AND rRefThkMm < DL_BIG)
   OR NOT (rBaseSoakMin > -DL_BIG AND rBaseSoakMin < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rVacuumKpa > -DL_BIG AND rVacuumKpa < DL_BIG)
   OR NOT (rAtmKpa > -DL_BIG AND rAtmKpa < DL_BIG)
   OR NOT (rActualSoakMin > -DL_BIG AND rActualSoakMin < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rStackThkMm <= DL_EPS) OR (rRefThkMm <= DL_EPS) OR (rBaseSoakMin <= 0.0) THEN
    bBad := TRUE;   // 厚度或基准时长非正，所需时长无意义
    nLevel := 2;
    RETURN;
END_IF;
IF (rVacuumKpa <= DL_EPS) OR (rAtmKpa <= DL_EPS) THEN
    bBad := TRUE;   // 绝压为零即无限真空，物理上不可达
    nLevel := 2;
    RETURN;
END_IF;
IF rVacuumKpa > rAtmKpa THEN
    bBad := TRUE;   // 绝压高于大气压，真空表信号反了
    nLevel := 2;
    RETURN;
END_IF;
IF rActualSoakMin < 0.0 THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜厚度因子（1.5 次幂：介于线性与平方之间，由基准点锚定）
rQ := rStackThkMm / rRefThkMm;
rThkF := EXPT(rQ, DL_EXP);

// 段 5｜真空因子（√(常压/绝压)；不真空时因子为 1，不产生小于 1 的"加速"）
rVacF := SQRT(rAtmKpa / rVacuumKpa);
IF rVacF < 1.0 THEN
    rVacF := 1.0;
END_IF;

// 段 6｜所需时长与充裕率
rNeedMin := rBaseSoakMin * rThkF * rVacF;
IF rNeedMin <= DL_EPS THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
rRatioPct := rActualSoakMin / rNeedMin * 100.0;

// 段 7｜判级
IF rRatioPct < 100.0 THEN
    nLevel := 2;    // 浸润不足：化成干区、析锂风险
ELSIF rRatioPct < DL_NEAR * 100.0 THEN
    nLevel := 1;    // 无富余
END_IF;

FC_DL_LithiumVacuumSoakCalc := rRatioPct;
END_FUNCTION
