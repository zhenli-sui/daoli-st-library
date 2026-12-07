(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LithiumStackCapacityCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·锂电（电芯装配 / 叠片配比）
 * 功能 (Function)       : 叠片电芯的正负极容量与 N/P 比核算。N/P 比（负极容量/
 *                         正极容量）是电芯设计的核心参数：小于 1 意味着充电时负极
 *                         装不下正极放出的锂，必然析锂；过大于 1 则负极过量、
 *                         首效低、能量密度受损。工程窗口通常 1.05~1.20，且必须
 *                         按"实际涂布面密度 × 层数"逐项算，不能拿设计值代替——
 *                         涂布面密度在幅宽方向有 ±2% 波动，正负极波动若同向叠加，
 *                         N/P 会偏出窗口，而这种偏出在装配时完全看不出来。
 *                         计算里两个固定陷阱：
 *                         一是单位，面密度 mg/cm²、比容量 mAh/g，面积 cm²，
 *                            三者相乘得 mAh 需除 1000（mg→g）；漏除会让容量
 *                            大 1000 倍，N/P 却仍"正常"（因为分子分母同错），
 *                            所以只看 N/P 查不出这个错，必须同时看绝对容量。
 *                         二是层数语义，叠片常按"层对"（一正一负为一对）计数，
 *                            若入参给的是总片数而非层对数，容量会差一倍。
 *                            本件按层对数计，入口注释写明。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《锂离子电池制造工艺》
 *                         极片设计与 N/P 比章、GB/T 31484 动力电池循环寿命；
 *                         绝对容量与 N/P 双口径为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 层对数 对，面积 cm²，面密度 mg/cm²，比容量 mAh/g。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nLayerPairs      : INT  ｜ 层对数（一正一负为一对）
// [IN   ] rElectrodeAreaCm2: REAL ｜ 单片有效面积 cm²（单面计）
// [IN   ] rCathLoading     : REAL ｜ 正极单面面密度 mg/cm²
// [IN   ] rAnodeLoading    : REAL ｜ 负极单面面密度 mg/cm²
// [IN   ] rCathSpecMahG    : REAL ｜ 正极比容量 mAh/g
// [IN   ] rAnodeSpecMahG   : REAL ｜ 负极比容量 mAh/g
// [IN   ] rNpMin           : REAL ｜ N/P 下限
// [IN   ] rNpMax           : REAL ｜ N/P 上限
// [OUT  ] rCathCapMah     : REAL ｜ 正极总容量 mAh
// [OUT  ] rAnodeCapMah    : REAL ｜ 负极总容量 mAh
// [OUT  ] rNpRatio        : REAL ｜ N/P 比
// [OUT  ] nLevel          : INT  ｜ 0 合格 1 边缘 2 窗口外或入参非法
// [OUT  ] bBad            : BOOL ｜ 入参非法
// [RET  ] N/P 比          : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   单极容量 mAh = 面积 × 面密度/1000 × 比容量
//   总容量 = 单极容量 × 层对数；N/P = 负极总容量/正极总容量
// 调用示例 / usage:
//   rN := FC_DL_LithiumStackCapacityCalc(nLayerPairs := 40, rElectrodeAreaCm2 := 120.0,
//           rCathLoading := 20.0, rAnodeLoading := 11.0, rCathSpecMahG := 165.0,
//           rAnodeSpecMahG := 350.0, rNpMin := 1.05, rNpMax := 1.20,
//           rCathCapMah => rCc, rAnodeCapMah => rAc, rNpRatio => rNp,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（配方便更或首件核对；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，INT 层数显式转 REAL
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LithiumStackCapacityCalc : REAL
VAR_INPUT
    nLayerPairs       : INT;    // 层对数 [pr] / Layer pairs [pr]
    rElectrodeAreaCm2 : REAL;   // 单片面积 [cm2] / Electrode area [cm2]
    rCathLoading      : REAL;   // 正极面密度 [mg/cm2] / Cathode loading [mg/cm2]
    rAnodeLoading     : REAL;   // 负极面密度 [mg/cm2] / Anode loading [mg/cm2]
    rCathSpecMahG     : REAL;   // 正极比容量 [mAh/g] / Cathode specific capacity
    rAnodeSpecMahG    : REAL;   // 负极比容量 [mAh/g] / Anode specific capacity
    rNpMin            : REAL;   // N/P 下限 [-] / N/P lower
    rNpMax            : REAL;   // N/P 上限 [-] / N/P upper
END_VAR
VAR_OUTPUT
    rCathCapMah  : REAL;   // 正极容量 [mAh] / Cathode capacity [mAh]
    rAnodeCapMah : REAL;   // 负极容量 [mAh] / Anode capacity [mAh]
    rNpRatio     : REAL;   // N/P [-] / N/P ratio
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 非法 / Bad
END_VAR
VAR
    rN     : REAL;   // 层对数 [-] / Layer pairs as REAL
    rCath1 : REAL;   // 单极正极容量 [mAh] / Single cathode capacity [mAh]
    rAnode1: REAL;   // 单极负极容量 [mAh] / Single anode capacity [mAh]
    rBand  : REAL;   // 边缘带宽度 [-] / Edge band width
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_NEAR: REAL := 0.25;     // 窗口内边缘带占窗宽比例 [-] / Edge band fraction
END_VAR

// 段 1｜预置
FC_DL_LithiumStackCapacityCalc := -1.0;
rCathCapMah := 0.0;
rAnodeCapMah := 0.0;
rNpRatio := 0.0;
nLevel := 0;
bBad := FALSE;
rN := 0.0;
rCath1 := 0.0;
rAnode1 := 0.0;
rBand := 0.0;

// 段 2｜非有限拦截
IF NOT (rElectrodeAreaCm2 > -DL_BIG AND rElectrodeAreaCm2 < DL_BIG)
   OR NOT (rCathLoading > -DL_BIG AND rCathLoading < DL_BIG)
   OR NOT (rAnodeLoading > -DL_BIG AND rAnodeLoading < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rCathSpecMahG > -DL_BIG AND rCathSpecMahG < DL_BIG)
   OR NOT (rAnodeSpecMahG > -DL_BIG AND rAnodeSpecMahG < DL_BIG)
   OR NOT (rNpMin > -DL_BIG AND rNpMin < DL_BIG)
   OR NOT (rNpMax > -DL_BIG AND rNpMax < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF nLayerPairs <= 0 THEN
    bBad := TRUE;   // 层对数非正，容量为零
    nLevel := 2;
    RETURN;
END_IF;
IF (rElectrodeAreaCm2 <= DL_EPS) OR (rCathLoading <= 0.0) OR (rAnodeLoading <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rCathSpecMahG <= 0.0) OR (rAnodeSpecMahG <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF rNpMax <= rNpMin THEN
    bBad := TRUE;   // N/P 窗口反了
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜单极容量（mg→g 除 1000，漏除会使绝对容量大 1000 倍）
rCath1 := rElectrodeAreaCm2 * (rCathLoading / 1000.0) * rCathSpecMahG;
rAnode1 := rElectrodeAreaCm2 * (rAnodeLoading / 1000.0) * rAnodeSpecMahG;
IF (rCath1 <= DL_EPS) OR (rAnode1 <= DL_EPS) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 5｜总容量（按层对数）
rN := INT_TO_REAL(nLayerPairs);
rCathCapMah := rCath1 * rN;
rAnodeCapMah := rAnode1 * rN;

// 段 6｜N/P 比与窗口判定（边缘带按窗宽比例取，避免绝对量把整个窗口吃掉）
rNpRatio := rAnodeCapMah / rCathCapMah;
rBand := (rNpMax - rNpMin) * DL_NEAR;
IF (rNpRatio < rNpMin) OR (rNpRatio > rNpMax) THEN
    nLevel := 2;    // <1 必析锂；过大量损失能量密度
ELSIF (rNpRatio < rNpMin + rBand) OR (rNpRatio > rNpMax - rBand) THEN
    nLevel := 1;    // 贴窗口边缘，涂布波动即可越界
END_IF;

FC_DL_LithiumStackCapacityCalc := rNpRatio;
END_FUNCTION
