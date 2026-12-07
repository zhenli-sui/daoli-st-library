(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvCellScreenMeshLifeCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏（电池片金属化 / 网版管理）
 * 功能 (Function)       : 网版剩余寿命估算与更换提示。网版是丝网工序的主要耗材，
 *                         它的失效不是"破了才算"——张力衰减到一定程度后，网版
 *                         回弹不足，印刷图形变形、湿重逐渐下偏、线宽变宽，这类
 *                         劣化是渐进的，等破版才换已经报废了几千片。
 *                         张力是最好用的寿命代理量：网版张力从初始值单调衰减到
 *                         下限（报废阈值），中间近似线性。所以剩余寿命按张力剩余
 *                         区间比例折算，而不是按印刷次数——因为不同图形、不同
 *                         浆料的磨蚀强度差别很大，同样是 5 万次，有的网版还剩
 *                         一半张力，有的已经到底。
 *                         但也不能只看张力：印刷次数本身有硬上限（网框、胶层寿命），
 *                         两条线取先到者，这是"双准则"。常见错法是把剩余次数写成
 *                         "上限 − 已印"，那等于假设所有网版都在同一时刻失效，
 *                         张力信息完全没用上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《晶体硅太阳电池制造技术》
 *                         丝网印刷网版管理章（张力衰减与图形保真）、网版张力
 *                         测试方法；张力-次数双准则为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 张力 N/cm（同一张力计口径），次数 次。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nPrintCount    : INT  ｜ 累计印刷次数
// [IN   ] rTensionInitN  : REAL ｜ 初始张力 N/cm
// [IN   ] rTensionNowN   : REAL ｜ 当前张力 N/cm
// [IN   ] rTensionMinN   : REAL ｜ 报废张力下限 N/cm
// [IN   ] nMaxPrints     : INT  ｜ 印刷次数硬上限 次
// [OUT  ] rTensionLossPct: REAL ｜ 张力衰减 %
// [OUT  ] nRemainTension : INT  ｜ 按张力折算的剩余次数
// [OUT  ] nRemainCount   : INT  ｜ 按次数折算的剩余次数
// [OUT  ] nRemainFinal   : INT  ｜ 最终剩余次数（双准则取小）
// [OUT  ] nLevel         : INT  ｜ 0 正常 1 寿命将尽 2 到期须换或入参非法
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 剩余次数       : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   张力衰减 % = (初始 − 当前)/初始 × 100
//   张力剩余次数 = 上限 × (当前 − 下限)/(初始 − 下限)
//   次数剩余 = 上限 − 已印；最终取两者较小值
// 调用示例 / usage:
//   rR := FC_DL_PvCellScreenMeshLifeCalc(nPrintCount := 32000, rTensionInitN := 22.0,
//           rTensionNowN := 16.5, rTensionMinN := 12.0, nMaxPrints := 60000,
//           rTensionLossPct => rTl, nRemainTension => nRt, nRemainCount => nRc,
//           nRemainFinal => nRf, nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（每班或每次换版检查；30~60 s）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  INT 与 REAL 混算处显式转换，避免隐式截断
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvCellScreenMeshLifeCalc : REAL
VAR_INPUT
    nPrintCount   : INT;    // 已印次数 [ea] / Print count [ea]
    rTensionInitN : REAL;   // 初始张力 [N/cm] / Initial tension [N/cm]
    rTensionNowN  : REAL;   // 当前张力 [N/cm] / Current tension [N/cm]
    rTensionMinN  : REAL;   // 报废下限 [N/cm] / Scrap tension [N/cm]
    nMaxPrints    : INT;    // 次数上限 [ea] / Max prints [ea]
END_VAR
VAR_OUTPUT
    rTensionLossPct : REAL;   // 张力衰减 [%] / Tension loss [%]
    nRemainTension  : INT;    // 张力剩余次数 [ea] / Remaining by tension [ea]
    nRemainCount    : INT;    // 次数剩余 [ea] / Remaining by count [ea]
    nRemainFinal    : INT;    // 最终剩余 [ea] / Final remaining [ea]
    nLevel          : INT;    // 等级 / Level
    bBad            : BOOL;   // 非法 / Bad
END_VAR
VAR
    rRemT  : REAL;   // 张力折算剩余实数 [-] / Remaining by tension (REAL)
    rSpan  : REAL;   // 张力区间 [N/cm] / Tension span [N/cm]
    rFrac  : REAL;   // 剩余比例 [-] / Remaining fraction
    nRemC  : INT;    // 次数剩余临时 [ea] / Remaining by count temp
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_WARN  : REAL := 20.0;     // 寿命将尽阈值 [%] / Low-life threshold [%]
END_VAR

// 段 1｜预置
FC_DL_PvCellScreenMeshLifeCalc := -1.0;
rTensionLossPct := 0.0;
nRemainTension := 0;
nRemainCount := 0;
nRemainFinal := 0;
nLevel := 0;
bBad := FALSE;
rRemT := 0.0;
rSpan := 0.0;
rFrac := 0.0;
nRemC := 0;

// 段 2｜非有限拦截
IF NOT (rTensionInitN > -DL_BIG AND rTensionInitN < DL_BIG)
   OR NOT (rTensionNowN > -DL_BIG AND rTensionNowN < DL_BIG)
   OR NOT (rTensionMinN > -DL_BIG AND rTensionMinN < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF nPrintCount < 0 THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF nMaxPrints <= 0 THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rTensionInitN <= 0.0) OR (rTensionMinN <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF rTensionInitN <= rTensionMinN THEN
    bBad := TRUE;   // 初始张力不高于下限：标定值填错
    nLevel := 2;
    RETURN;
END_IF;
IF rTensionNowN > rTensionInitN THEN
    bBad := TRUE;   // 张力比初始还高：新网版复测或张力计口径变了
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜张力衰减
rTensionLossPct := (rTensionInitN - rTensionNowN) / rTensionInitN * 100.0;

// 段 5｜张力折算剩余（低于下限即 0，不出现负次数）
rSpan := rTensionInitN - rTensionMinN;
IF rTensionNowN <= rTensionMinN THEN
    rFrac := 0.0;
ELSE
    rFrac := (rTensionNowN - rTensionMinN) / rSpan;
END_IF;
IF rFrac > 1.0 THEN
    rFrac := 1.0;
END_IF;
rRemT := INT_TO_REAL(nMaxPrints) * rFrac;
nRemainTension := REAL_TO_INT(rRemT);

// 段 6｜次数折算剩余（硬上限）
nRemC := nMaxPrints - nPrintCount;
IF nRemC < 0 THEN
    nRemC := 0;
END_IF;
nRemainCount := nRemC;

// 段 7｜双准则取小
IF nRemainTension < nRemainCount THEN
    nRemainFinal := nRemainTension;
ELSE
    nRemainFinal := nRemainCount;
END_IF;

// 段 8｜判级：到期即 2 级，剩余不足 20% 提示备版
IF (nRemainFinal <= 0) OR (rTensionNowN <= rTensionMinN) THEN
    nLevel := 2;
ELSIF INT_TO_REAL(nRemainFinal) < INT_TO_REAL(nMaxPrints) * DL_WARN / 100.0 THEN
    nLevel := 1;
END_IF;

FC_DL_PvCellScreenMeshLifeCalc := rRemT;
END_FUNCTION
