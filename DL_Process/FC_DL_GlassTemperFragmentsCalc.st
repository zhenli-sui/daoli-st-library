(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassTemperFragmentsCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·玻璃深加工（钢化碎片）
 * 功能 (Function)       : 钢化玻璃碎片状态归一化与分级。钢化玻璃的安全属性不在"强度"，
 *                         而在破碎形态：碎成钝角小颗粒而非锐角大块。判定口径为固定取样
 *                         面积内的碎片数，现场取样区面积常与标准区(50mm×50mm=25cm²)不等，
 *                         故必须先把实测片数按面积归一化到 25cm² 再比阈值，直接拿总片数
 *                         比阈值会在取样区偏大时误判合格、偏小时误判不合格。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 15763.2《建筑用安全玻璃 第2部分：
 *                         钢化玻璃》碎片状态试验（50mm×50mm 区域内碎片数不少于 40 片）；
 *                         面积归一化与三档分级为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；DINT_TO_REAL 为标准转换。
 * 接口约定 (Contract)   : 片数无量纲，面积为 cm²；归一化基准固定 25cm²。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nFragTotal    : DINT ｜ 全部取样区内碎片总数 片
// [IN   ] nAreaCnt      : INT  ｜ 取样区个数 个
// [IN   ] rAreaEachCm2  : REAL ｜ 单个取样区面积 cm²（标准区 25.0）
// [OUT  ] rPerArea      : REAL ｜ 每取样区平均片数 片
// [OUT  ] rPer25        : REAL ｜ 归一化到 25cm² 的片数 片
// [OUT  ] nLevel        : INT  ｜ 0 合格 1 边缘需复检 2 不合格
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 归一化片数    : REAL ｜ 片/25cm²，非法时返回 -1.0
// 计算口径 / formula: 均值=片数/区数；归一化=均值×(25/单区面积)；阈值 40 合格、30 边缘
// 调用示例 / usage:
//   rF := FC_DL_GlassTemperFragmentsCalc(nFragTotal := 214, nAreaCnt := 5,
//           rAreaEachCm2 := 25.0, rPerArea => rPA, rPer25 => rP25,
//           nLevel => nLv, bBad => bB);   // 214/5=42.8 → 合格
// 扫描周期 / 事件触发（每片试验玻璃破碎后人工计数录入一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；仅按建筑玻璃 4~12mm 口径，压花/夹层另判
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GlassTemperFragmentsCalc : REAL
VAR_INPUT
    nFragTotal   : DINT;   // 碎片总数 [片] / Total fragments [-]
    nAreaCnt     : INT;    // 取样区个数 [个] / Areas counted [-]
    rAreaEachCm2 : REAL;   // 单区面积 [cm2] / Area per zone [cm2]
END_VAR
VAR_OUTPUT
    rPerArea : REAL;   // 平均片数 [片] / Mean per zone [-]
    rPer25   : REAL;   // 归一化片数 [片/25cm2] / Normalised count [-]
    nLevel   : INT;    // 等级 / Level
    bBad     : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rCnt : REAL;   // 区数实数化 [-] / Area count as real [-]
END_VAR
VAR CONSTANT
    DL_BIG     : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_AREA_REF: REAL := 25.0;     // 标准取样面积 [cm2] / Reference area [cm2]
    DL_TH_PASS : REAL := 40.0;     // 合格阈值 [片] / Pass threshold [-]
    DL_TH_WARN : REAL := 30.0;     // 边缘阈值 [片] / Marginal threshold [-]
END_VAR

// 段 1｜预置
FC_DL_GlassTemperFragmentsCalc := -1.0;
rPerArea := 0.0;
rPer25 := 0.0;
nLevel := 0;
bBad := FALSE;
rCnt := 0.0;

// 段 2｜非有限拦截（面积是分母，NaN/Inf 会污染整条判定链）
IF NOT (rAreaEachCm2 > -DL_BIG AND rAreaEachCm2 < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：区数须 >=1，面积为正，片数不得为负
IF (nAreaCnt <= 0) OR (nFragTotal < 0) OR (rAreaEachCm2 <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜均值与面积归一化（先把分母换成实数再除，避免整数除法截断）
rCnt := INT_TO_REAL(nAreaCnt);
rPerArea := DINT_TO_REAL(nFragTotal) / rCnt;
rPer25 := rPerArea * DL_AREA_REF / rAreaEachCm2;

// 段 5｜三档分级：达标 / 边缘（复检） / 不合格
IF rPer25 >= DL_TH_PASS THEN
    nLevel := 0;
ELSIF rPer25 >= DL_TH_WARN THEN
    nLevel := 1;   // 30~40 之间：试验离散性内，需另取一片复检
ELSE
    nLevel := 2;   // 碎片过大，钢化不足（冷却强度不够或原片应力不均）
END_IF;

FC_DL_GlassTemperFragmentsCalc := rPer25;
END_FUNCTION
