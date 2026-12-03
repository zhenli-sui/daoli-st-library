(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MachineGrindingSpecificEnergyCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（磨削与精度）
 * 功能 (Function)       :
 *                         比磨削能核算。磨削的「费不费劲」不能看磨削力绝对值：同一台机床换大直径砂轮、
 *                         提高线速度后切向力会下降，但单位去除体积消耗的能量（比磨削能 u）基本不变——
 *                         u 才是与材料、砂轮钝化程度挂钩的工艺量。u 突然上升 30% 以上通常意味着砂轮堵塞
 *                         或钝化，继续磨就会烧伤（回火色、白层），此时应当修整而不是降进给。
 *                         本件由切向力与运动参数反算去除率 Q 与比磨削能 u，并给出磨削功率，用于判断
 *                         「是工艺参数变了」还是「砂轮状态变了」——现场最常见的误判是把钝化当参数问题，
 *                         一味降进给，结果 Q 掉一半、u 反而更高，烧伤照旧。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《机械加工工艺手册》磨削章比磨削能典型值（钢件 20~60 J/mm3、硬质合金 40~90 J/mm3）
 *                         与磨削功率 P = Ft·vs 的换算；比磨削能为功率除以材料去除率，属独立工艺语义。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         标准数学函数，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 力 N，线速度 m/s，深度/宽度 mm，进给 mm/s，比能 J/mm3。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTangForceN : REAL ｜ 切向磨削力 N（测力仪或主轴功率反算）
// [IN   ] rWheelSpeed : REAL ｜ 砂轮线速度 vs m/s
// [IN   ] rDepthMm    : REAL ｜ 磨削深度 ap mm（径向）
// [IN   ] rWidthMm    : REAL ｜ 磨削宽度 ae mm（轴向接触长度）
// [IN   ] rFeedMmS    : REAL ｜ 工件进给速度 vw mm/s
// [IN   ] rULimit     : REAL ｜ 该材料/砂轮组合的比磨削能上限 J/mm3
// [OUT  ] rRemoveRate : REAL ｜ 材料去除率 Q mm3/s
// [OUT  ] rSpecEnergy : REAL ｜ 比磨削能 u J/mm3
// [OUT  ] rPowerW     : REAL ｜ 磨削功率 W
// [OUT  ] nLevel      : INT  ｜ 0 正常 1 接近上限 2 超限（堵塞/钝化/烧伤风险）
// [OUT  ] bBad        : BOOL ｜ 入参非法
// 计算口径 / formula:
//   Q = ap × ae × vw  [mm3/s]
//   P = Ft × vs        [W]（N × m/s = W）
//   u = P / Q          [J/mm3]（W 与 mm3/s 相除即为 J/mm3，不得再乘 1000）
//   判级：u > rULimit → 2；u × 1.25 > rULimit → 1（接近带 25%，钝化前兆）
// 调用示例 / usage:
//   rU := FC_DL_MachineGrindingSpecificEnergyCalc(rTangForceN := 120.0, rWheelSpeed := 35.0,
//            rDepthMm := 0.02, rWidthMm := 15.0, rFeedMmS := 8.0, rULimit := 60.0,
//            rRemoveRate => rQ, rSpecEnergy => rU, rPowerW => rP,
//            nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每完成一个磨削行程或每 100 ms 采样一次），不参与周期扫描
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 REAL 有效位约 7 位，微米级量值比较须留余量，不用等号判
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MachineGrindingSpecificEnergyCalc : REAL
VAR_INPUT
    rTangForceN : REAL;   // 切向磨削力 [N] / Tangential grinding force
    rWheelSpeed : REAL;   // 砂轮线速度 [m/s] / Wheel peripheral speed
    rDepthMm    : REAL;   // 磨削深度 [mm] / Depth of cut
    rWidthMm    : REAL;   // 磨削宽度 [mm] / Contact width
    rFeedMmS    : REAL;   // 工件进给 [mm/s] / Work feed
    rULimit     : REAL;   // 比磨削能上限 [J/mm3] / Specific energy limit
END_VAR
VAR_OUTPUT
    rRemoveRate : REAL;   // 去除率 [mm3/s] / Material removal rate
    rSpecEnergy : REAL;   // 比磨削能 [J/mm3] / Specific grinding energy
    rPowerW     : REAL;   // 磨削功率 [W] / Grinding power
    nLevel      : INT;    // 等级 / Level
    bBad        : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_NEAR : REAL := 1.25;     // 接近带上限倍数 [-] / Near-limit band
END_VAR

// 段 1｜预置（返回值非法时给 -1）
FC_DL_MachineGrindingSpecificEnergyCalc := -1.0;
rRemoveRate := 0.0;
rSpecEnergy := 0.0;
rPowerW := 0.0;
nLevel := 0;
bBad := FALSE;

// 段 2｜非有限拦截（NaN/Inf 会污染全部下游比较）
IF NOT (rTangForceN > -DL_BIG AND rTangForceN < DL_BIG)
   OR NOT (rWheelSpeed > -DL_BIG AND rWheelSpeed < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rDepthMm > -DL_BIG AND rDepthMm < DL_BIG)
   OR NOT (rWidthMm > -DL_BIG AND rWidthMm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rFeedMmS > -DL_BIG AND rFeedMmS < DL_BIG)
   OR NOT (rULimit > -DL_BIG AND rULimit < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸（去除率三项任为零则 Q=0，不能作分母）
IF (rWheelSpeed <= 0.0) OR (rDepthMm <= 0.0)
   OR (rWidthMm <= 0.0) OR (rFeedMmS <= 0.0) THEN
    bBad := TRUE;   // 运动参数缺失：机床未真正进给
    nLevel := 2;
    RETURN;
END_IF;
IF rTangForceN < 0.0 THEN
    bBad := TRUE;   // 负向力说明测力仪方向标定反了
    nLevel := 2;
    RETURN;
END_IF;
IF rULimit <= 0.0 THEN
    bBad := TRUE;   // 无判据不可判级
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜去除率与功率
rRemoveRate := rDepthMm * rWidthMm * rFeedMmS;   // [mm3/s]
rPowerW := rTangForceN * rWheelSpeed;            // [W]

// 段 5｜比磨削能（空磨时力趋零，u 趋零，属合法但不代表锋利）
IF rRemoveRate > 0.0 THEN
    rSpecEnergy := rPowerW / rRemoveRate;        // [J/mm3]
END_IF;

// 段 6｜判级
IF rSpecEnergy > rULimit THEN
    nLevel := 2;    // 砂轮堵塞/钝化，继续磨将烧伤
ELSIF rSpecEnergy * DL_NEAR > rULimit THEN
    nLevel := 1;    // 接近上限：准备修整
END_IF;

FC_DL_MachineGrindingSpecificEnergyCalc := rSpecEnergy;
END_FUNCTION
