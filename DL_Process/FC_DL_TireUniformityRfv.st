(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireUniformityRfv
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·轮胎（均匀性）
 * 功能 (Function)       : 径向力波动 RFV 与侧向力波动 LFV 判定。RFV 取一周内径向力
 *                         峰峰值的一半（一次谐波幅值），LFV 同理取侧向；再按限值比例
 *                         分级。RFV 超限来自接头重量不均或帘布搭接，LFV 超限多为带束层
 *                         错位，两者需分开判才能指向不同工位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 18505 轮胎动平衡与均匀性
 *                         试验方法、ECE R30 均匀性限值口径；峰峰半幅定义为独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 力单位 N，限值单位 N；比值无因次。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rRadMaxN    : REAL ｜ 径向力最大值 N
// [IN   ] rRadMinN    : REAL ｜ 径向力最小值 N
// [IN   ] rLatMaxN    : REAL ｜ 侧向力最大值 N
// [IN   ] rLatMinN    : REAL ｜ 侧向力最小值 N
// [IN   ] rRfvLimitN  : REAL ｜ RFV 限值 N
// [IN   ] rLfvLimitN  : REAL ｜ LFV 限值 N
// [OUT  ] rRfvN       : REAL ｜ 径向力波动 N
// [OUT  ] rLfvN       : REAL ｜ 侧向力波动 N
// [OUT  ] rRatio      : REAL ｜ 两者占限值的较大比例 [-]
// [OUT  ] nCause      : INT  ｜ 1 仅 RFV 超 2 仅 LFV 超 3 两者均超 0 合格
// [OUT  ] nLevel      : INT  ｜ 0 合格 1 接近限值(≥80%) 2 超限
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] RFV        : REAL ｜ N，非法时返回 -1.0
// 计算口径 / formula: RFV=(RadMax−RadMin)/2；LFV=(LatMax−LatMin)/2；比例=max(RFV/Lr, LFV/Ll)
// 调用示例 / usage:
//   rR := FC_DL_TireUniformityRfv(rRadMaxN := 812.0, rRadMinN := 705.0,
//           rLatMaxN := 340.0, rLatMinN := 295.0, rRfvLimitN := 60.0, rLfvLimitN := 30.0,
//           rRfvN => rR, rLfvN => rL, rRatio => rRt, nCause => nC, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每胎均匀性试验一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；峰峰值须为同一周、同一负荷与气压下的数据
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TireUniformityRfv : REAL
VAR_INPUT
    rRadMaxN   : REAL;   // 径向最大 [N] / Radial max [N]
    rRadMinN   : REAL;   // 径向最小 [N] / Radial min [N]
    rLatMaxN   : REAL;   // 侧向最大 [N] / Lateral max [N]
    rLatMinN   : REAL;   // 侧向最小 [N] / Lateral min [N]
    rRfvLimitN : REAL;   // RFV 限值 [N] / RFV limit [N]
    rLfvLimitN : REAL;   // LFV 限值 [N] / LFV limit [N]
END_VAR
VAR_OUTPUT
    rRfvN      : REAL;   // 径向波动 [N] / Radial force variation [N]
    rLfvN      : REAL;   // 侧向波动 [N] / Lateral force variation [N]
    rRatio     : REAL;   // 占限值比例 [-] / Ratio to limit [-]
    nCause     : INT;    // 超限分支 / Exceeding branch
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rRadRatio  : REAL;   // 径向比例 [-] / Radial ratio [-]
    rLatRatio  : REAL;   // 侧向比例 [-] / Lateral ratio [-]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_TireUniformityRfv := -1.0;
rRfvN := 0.0;
rLfvN := 0.0;
rRatio := 0.0;
nCause := 0;
nLevel := 0;
bBad := FALSE;
rRadRatio := 0.0;
rLatRatio := 0.0;

// 段 2｜非有限拦截
IF NOT (rRadMaxN > -DL_BIG AND rRadMaxN < DL_BIG)
   OR NOT (rRadMinN > -DL_BIG AND rRadMinN < DL_BIG)
   OR NOT (rLatMaxN > -DL_BIG AND rLatMaxN < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rLatMinN > -DL_BIG AND rLatMinN < DL_BIG)
   OR NOT (rRfvLimitN > -DL_BIG AND rRfvLimitN < DL_BIG)
   OR NOT (rLfvLimitN > -DL_BIG AND rLfvLimitN < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：限值须正；最大值不得小于最小值（传感器极性接反或标定错）
IF rRfvLimitN <= DL_EPS OR rLfvLimitN <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rRadMaxN < rRadMinN OR rLatMaxN < rLatMinN THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜峰峰值半幅
rRfvN := (rRadMaxN - rRadMinN) / 2.0;
rLfvN := (rLatMaxN - rLatMinN) / 2.0;

// 段 5｜占限值比例，取两者较大
rRadRatio := rRfvN / rRfvLimitN;
rLatRatio := rLfvN / rLfvLimitN;
rRatio := rRadRatio;
IF rLatRatio > rRatio THEN
    rRatio := rLatRatio;
END_IF;

// 段 6｜超限分支（供追溯工位）
IF rRadRatio > 1.0 AND rLatRatio > 1.0 THEN
    nCause := 3;
ELSIF rRadRatio > 1.0 THEN
    nCause := 1;
ELSIF rLatRatio > 1.0 THEN
    nCause := 2;
ELSE
    nCause := 0;
END_IF;

// 段 7｜分级：80% 接近限值，100% 超限
IF rRatio > 1.0 THEN
    nLevel := 2;
ELSIF rRatio >= 0.80 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_TireUniformityRfv := rRfvN;
END_FUNCTION
