(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GrainMoldRiskIndexCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·农业（粮食烘干与清理）
 * 功能 (Function)       :
 *                         储粮霉变风险指数与安全存放时间。霉变不是单看水分：同样的 15% 水分，20 °C 能放一个多月，
 *                         30 °C 只能放两周——温度每升 10 K 安全期大约减半（微生物生长速率的 Q10 律）。本件用
 *                         「水分超出安全水分的倍数」的平方与温度减半律合成安全小时数，再与已存放时间比，得到
 *                         风险比与分级。这样现场可以用一个数回答「这仓粮还能压几天再通风」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《粮食储藏学》安全水分与微生物生长温度系数（Q10 ≈ 2）、GB/T 粮食储藏技术规范；
 *                         以超额水分的平方衰减与温度减半律合成安全时为工程近似，参数可标定。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         EXPT 幂运算，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 水分湿基 %，温度 °C，时间 h。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rMoistPct   : REAL ｜ 粮堆水分（湿基）%
// [IN   ] rTempC      : REAL ｜ 粮堆温度 °C
// [IN   ] rElapsedH   : REAL ｜ 已存放时间 h
// [IN   ] rSafeMoist  : REAL ｜ 该粮种安全水分 %（小麦 13.5、玉米 14）
// [IN   ] rBaseHours  : REAL ｜ 安全水分、20 °C 下的基准安全期 h（约 240）
// [OUT  ] rExcessPct  : REAL ｜ 超额水分 %
// [OUT  ] rSafeH      : REAL ｜ 当前条件下安全存放时间 h
// [OUT  ] rRiskRatio  : REAL ｜ 风险比（已放/安全期）
// [OUT  ] rRiskIndex  : REAL ｜ 风险指数 0~100
// [OUT  ] nLevel      : INT  ｜ 0 安全 1 关注（>0.7）2 高危（>1.0）
// [OUT  ] bBad        : BOOL ｜ 入参非法
// 计算口径 / formula:
//   超额水分 = 水分 − 安全水分（≤0 视为安全，风险恒 0）
//   安全时 = 基准 × (1 / 超额水分²) × 0.5^((温度 − 20)/10)  [h]
//   风险比 = 已存放 / 安全时
//   风险指数 = 100 × 风险比（上限 100）
// 调用示例 / usage:
//   rK := FC_DL_GrainMoldRiskIndexCalc(rMoistPct := 15.5, rTempC := 28.0, rElapsedH := 96.0,
//           rSafeMoist := 13.5, rBaseHours := 240.0, rExcessPct => rEx,
//           rSafeH => rSh, rRiskRatio => rRr, rRiskIndex => rRi,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 周期扫描（建议 1~10 min，慢变量）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 水分按湿基百分数输入，干基换算在函数内完成，调用方不要预换算
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GrainMoldRiskIndexCalc : REAL
VAR_INPUT
    rMoistPct  : REAL;   // 粮堆水分 [%] / Grain moisture
    rTempC     : REAL;   // 粮堆温度 [C] / Grain temperature
    rElapsedH  : REAL;   // 已存放 [h] / Elapsed storage time
    rSafeMoist : REAL;   // 安全水分 [%] / Safe moisture
    rBaseHours : REAL;   // 基准安全期 [h] / Base safe hours
END_VAR
VAR_OUTPUT
    rExcessPct : REAL;   // 超额水分 [%] / Excess moisture
    rSafeH     : REAL;   // 安全时 [h] / Safe hours
    rRiskRatio : REAL;   // 风险比 [-] / Risk ratio
    rRiskIndex : REAL;   // 风险指数 [-] / Risk index
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_HUND  : REAL := 100.0;    // 百分制 [-] / percent
    DL_TREF  : REAL := 20.0;     // 参考温度 [C] / reference temperature
    DL_Q10   : REAL := 0.5;      // 每 10 K 减半 [-] / halving per 10 K
    DL_TEN   : REAL := 10.0;     // 温度步长 [K] / temperature step
    DL_WATCH : REAL := 0.7;      // 关注阈值 [-] / watch threshold
    DL_HI    : REAL := 1.0;      // 高危阈值 [-] / high threshold
END_VAR
VAR
    rTFact : REAL;   // 温度因子 [-] / temperature factor
END_VAR

// 段 1｜预置
FC_DL_GrainMoldRiskIndexCalc := 0.0;
rExcessPct := 0.0;
rSafeH := DL_BIG;
rRiskRatio := 0.0;
rRiskIndex := 0.0;
nLevel := 0;
bBad := FALSE;
rTFact := 1.0;

// 段 2｜非有限拦截
IF NOT (rMoistPct > -DL_BIG AND rMoistPct < DL_BIG)
   OR NOT (rTempC > -DL_BIG AND rTempC < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rElapsedH > -DL_BIG AND rElapsedH < DL_BIG)
   OR NOT (rSafeMoist > -DL_BIG AND rSafeMoist < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rBaseHours > -DL_BIG AND rBaseHours < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rSafeMoist <= 0.0) OR (rSafeMoist >= 100.0) OR (rBaseHours <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rMoistPct < 0.0) OR (rMoistPct >= 100.0) OR (rElapsedH < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜超额水分（不超即安全，直接给零风险）
rExcessPct := rMoistPct - rSafeMoist;
IF rExcessPct <= 0.0 THEN
    rExcessPct := 0.0;
    rSafeH := DL_BIG;
    rRiskRatio := 0.0;
    rRiskIndex := 0.0;
    nLevel := 0;
    FC_DL_GrainMoldRiskIndexCalc := 0.0;
    RETURN;
END_IF;

// 段 5｜温度因子（每升 10 K 安全期减半）与安全时（超额水分平方衰减）
rTFact := EXPT(DL_Q10, (rTempC - DL_TREF) / DL_TEN);
rSafeH := rBaseHours / (rExcessPct * rExcessPct) * rTFact;

// 段 6｜风险比与指数
IF rSafeH > 0.0 THEN
    rRiskRatio := rElapsedH / rSafeH;
ELSE
    rRiskRatio := 1.0E6;    // 安全时退化：直接给饱和风险
END_IF;
rRiskIndex := DL_HUND * rRiskRatio;
IF rRiskIndex > DL_HUND THEN
    rRiskIndex := DL_HUND;
END_IF;

// 段 7｜判级
IF rRiskRatio > DL_HI THEN
    nLevel := 2;    // 已超安全期：立即通风或出仓
ELSIF rRiskRatio > DL_WATCH THEN
    nLevel := 1;
END_IF;

FC_DL_GrainMoldRiskIndexCalc := rRiskIndex;
END_FUNCTION
