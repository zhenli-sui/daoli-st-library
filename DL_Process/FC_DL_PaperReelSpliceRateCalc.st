(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperReelSpliceRateCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（涂布与整饰 / 复卷成件）
 * 功能 (Function)       : 复卷接头率与卷长合规核算。客户验收看的不是"这卷有几个
 *                         接头"，而是"每千米几个接头"——同一台复卷机，2 米幅宽的
 *                         大卷接头天然多，用绝对数判等会把正常大卷判成降等品；
 *                         反过来，短卷只 1 个接头也可能折算成每千米 5 个。
 *                         所以必须先按长度归一，再与等级限值比。
 *                         另一个容易漏的是"零接头"这一支：接头数为 0 时平均无接头
 *                         长度是无穷大，直接做除法会抛除零，很多实现就把这一支
 *                         静默返回 0，结果"零接头的好卷"被报成"接头率 0 但均长 0"，
 *                         统计报表上一眼看去像异常卷。本件明确区分"零接头 → 均长
 *                         置为卷长"的语义，并单独给出标志位。
 *                         卷长低于工艺下限时即使接头率为 0 也不合格（小卷无法上机），
 *                         这一条单列，不参与接头率判级，避免两个缺陷互相掩盖。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《涂布加工纸》复卷与成品卷
 *                         验收（每千米接头限值、最小卷长）；零接头语义为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 接头个数，卷长 m，限值 个/km。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nSpliceCount    : INT  ｜ 本卷接头个数
// [IN   ] rReelLengthM    : REAL ｜ 本卷长度 m
// [IN   ] rLimitPerKm     : REAL ｜ 等级限值 个/km
// [IN   ] rMinRunLengthM  : REAL ｜ 最小合规卷长 m（工艺给定）
// [OUT  ] rPerKm          : REAL ｜ 接头率 个/km
// [OUT  ] rAvgRunLenM     : REAL ｜ 平均无接头长度 m（零接头时等于卷长）
// [OUT  ] bZeroSplice     : BOOL ｜ 本卷无接头
// [OUT  ] bShortRoll      : BOOL ｜ 卷长低于下限
// [OUT  ] nLevel          : INT  ｜ 0 合格 1 接近限值 2 超限或入参非法
// [OUT  ] bBad            : BOOL ｜ 入参非法
// [RET  ] 接头率 个/km    : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   接头率 = 接头数 / (卷长/1000)
//   平均无接头长度 = 接头数为 0 ? 卷长 : 卷长/接头数
// 调用示例 / usage:
//   rK := FC_DL_PaperReelSpliceRateCalc(nSpliceCount := 3, rReelLengthM := 8200.0,
//           rLimitPerKm := 0.5, rMinRunLengthM := 4000.0,
//           rPerKm => rPk, rAvgRunLenM => rAl, bZeroSplice => bZs,
//           bShortRoll => bSr, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每卷复卷完成时算一次；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  INT 与 REAL 混算处显式 INT_TO_REAL，无隐式转换依赖
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperReelSpliceRateCalc : REAL
VAR_INPUT
    nSpliceCount   : INT;    // 接头数 [ea] / Splice count [ea]
    rReelLengthM   : REAL;   // 卷长 [m] / Reel length [m]
    rLimitPerKm    : REAL;   // 限值 [1/km] / Limit [1/km]
    rMinRunLengthM : REAL;   // 最小卷长 [m] / Minimum reel length [m]
END_VAR
VAR_OUTPUT
    rPerKm      : REAL;   // 接头率 [1/km] / Splices per km
    rAvgRunLenM : REAL;   // 均长 [m] / Average run length [m]
    bZeroSplice : BOOL;   // 零接头 / No splice
    bShortRoll  : BOOL;   // 短卷 / Short roll
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 非法 / Bad
END_VAR
VAR
    rN   : REAL;   // 接头数实数化 [-] / Splice count as REAL
    rKm  : REAL;   // 卷长千米 [km] / Length in km
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_NEAR  : REAL := 0.8;      // 接近限值系数 [-] / Near-limit factor
END_VAR

// 段 1｜预置
FC_DL_PaperReelSpliceRateCalc := -1.0;
rPerKm := 0.0;
rAvgRunLenM := 0.0;
bZeroSplice := FALSE;
bShortRoll := FALSE;
nLevel := 0;
bBad := FALSE;
rN := 0.0;
rKm := 0.0;

// 段 2｜非有限拦截
IF NOT (rReelLengthM > -DL_BIG AND rReelLengthM < DL_BIG)
   OR NOT (rLimitPerKm > -DL_BIG AND rLimitPerKm < DL_BIG)
   OR NOT (rMinRunLengthM > -DL_BIG AND rMinRunLengthM < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF rReelLengthM <= DL_EPS THEN
    bBad := TRUE;   // 卷长为零，接头率无分母
    nLevel := 2;
    RETURN;
END_IF;
IF nSpliceCount < 0 THEN
    bBad := TRUE;   // 负接头数即计数信号错
    nLevel := 2;
    RETURN;
END_IF;
IF rLimitPerKm < 0.0 THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜归一化到每千米
rN := INT_TO_REAL(nSpliceCount);
rKm := rReelLengthM / 1000.0;
IF rKm <= DL_EPS THEN
    bBad := TRUE;   // 卷长不足 1 mm，属数据异常
    nLevel := 2;
    RETURN;
END_IF;
rPerKm := rN / rKm;

// 段 5｜平均无接头长度：零接头时语义为"整卷无接头"
IF nSpliceCount = 0 THEN
    bZeroSplice := TRUE;
    rAvgRunLenM := rReelLengthM;
ELSE
    rAvgRunLenM := rReelLengthM / rN;
END_IF;

// 段 6｜接头率判级
IF rPerKm > rLimitPerKm THEN
    nLevel := 2;
ELSIF rPerKm > rLimitPerKm * DL_NEAR THEN
    nLevel := 1;
END_IF;

// 段 7｜短卷单列（不掩盖接头率，也不被接头率掩盖）
IF (rMinRunLengthM > 0.0) AND (rReelLengthM < rMinRunLengthM) THEN
    bShortRoll := TRUE;
    nLevel := 2;
END_IF;

FC_DL_PaperReelSpliceRateCalc := rPerKm;
END_FUNCTION
