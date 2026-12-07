(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvCellLpcvdBoatUniformityCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏（电池片镀膜 / LPCVD）
 * 功能 (Function)       : LPCVD 舟内（片间）膜厚均匀性与轴向梯度判定。LPCVD 是多片
 *                         立式成膜，气体从舟底进入、沿舟体向上逐步消耗，所以膜厚
 *                         天生呈"下厚上薄"的轴向梯度；这不是随机波动，而是有方向
 *                         的系统偏差。因此判均匀性必须把"极差"与"梯度"分开：
 *                         极差大 + 梯度小 → 炉管径向气流不均（换石英管或调匀气板）；
 *                         极差大 + 梯度大 → 前驱体耗尽（提流量或降装载量）。
 *                         只报一个"均匀性 X%"无法指导处置，这是本件与单片五点
 *                         均匀性件的根本区别。
 *                         梯度用（舟尾−舟头）/均值，带符号输出：正负号直接告诉
 *                         工艺员是"上面薄"还是"下面薄"，符号看反了会把补气方向
 *                         调反，越调越差。
 *                         另有"最差舟位"输出，定位到具体片位后可直接查该位的
 *                         托盘热接触与气流孔是否堵塞。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《晶体硅太阳电池制造技术》
 *                         LPCVD 成膜章（前驱体沿舟耗尽）、半导体炉管均匀性惯例；
 *                         极差-梯度分离判据为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 膜厚 nm，均匀性/梯度 %，舟位 1~5 自下而上。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rBoat1ThkNm : REAL ｜ 1 号舟位（最下）膜厚 nm
// [IN   ] rBoat2ThkNm : REAL ｜ 2 号舟位膜厚 nm
// [IN   ] rBoat3ThkNm : REAL ｜ 3 号舟位（中间）膜厚 nm
// [IN   ] rBoat4ThkNm : REAL ｜ 4 号舟位膜厚 nm
// [IN   ] rBoat5ThkNm : REAL ｜ 5 号舟位（最上）膜厚 nm
// [IN   ] rTargetThk  : REAL ｜ 目标膜厚 nm
// [IN   ] rUnifLimit  : REAL ｜ 片间均匀性限值 %（半极差）
// [IN   ] rGradLimit  : REAL ｜ 轴向梯度限值 %（绝对量比较）
// [OUT  ] rMeanThk    : REAL ｜ 平均膜厚 nm
// [OUT  ] rHalfRange  : REAL ｜ 片间半极差 %
// [OUT  ] rGradient   : REAL ｜ 轴向梯度 %（正=上薄）
// [OUT  ] nWorstPos   : INT  ｜ 偏离目标最大的舟位 1~5
// [OUT  ] rWorstDevPct: REAL ｜ 最差舟位偏差 %
// [OUT  ] nLevel      : INT  ｜ 0 合格 1 边缘 2 超差或入参非法
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 平均膜厚 nm : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   平均 = Σ/5；半极差 % = (max−min)/(2×均值)×100
//   梯度 % = (1 号位 − 5 号位)/均值×100（正=上薄，与前驱体耗尽方向一致）
//   最差舟位 = |偏差| 最大者
// 调用示例 / usage:
//   rM := FC_DL_PvCellLpcvdBoatUniformityCalc(rBoat1ThkNm := 82.0, rBoat2ThkNm := 80.0,
//           rBoat3ThkNm := 78.0, rBoat4ThkNm := 75.0, rBoat5ThkNm := 72.0,
//           rTargetThk := 78.0, rUnifLimit := 8.0, rGradLimit := 6.0,
//           rMeanThk => rMn, rHalfRange => rHr, rGradient => rGd, nWorstPos => nWp,
//           rWorstDevPct => rWd, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每舟出炉抽测；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  五舟位固定展开，纯四则
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvCellLpcvdBoatUniformityCalc : REAL
VAR_INPUT
    rBoat1ThkNm : REAL;   // 1 号位膜厚 [nm] / Boat pos 1 thickness [nm]
    rBoat2ThkNm : REAL;   // 2 号位膜厚 [nm] / Boat pos 2 thickness [nm]
    rBoat3ThkNm : REAL;   // 3 号位膜厚 [nm] / Boat pos 3 thickness [nm]
    rBoat4ThkNm : REAL;   // 4 号位膜厚 [nm] / Boat pos 4 thickness [nm]
    rBoat5ThkNm : REAL;   // 5 号位膜厚 [nm] / Boat pos 5 thickness [nm]
    rTargetThk  : REAL;   // 目标膜厚 [nm] / Target thickness [nm]
    rUnifLimit  : REAL;   // 均匀性限值 [%] / Uniformity limit [%]
    rGradLimit  : REAL;   // 梯度限值 [%] / Gradient limit [%]
END_VAR
VAR_OUTPUT
    rMeanThk     : REAL;   // 平均膜厚 [nm] / Mean thickness [nm]
    rHalfRange   : REAL;   // 片间半极差 [%] / Boat half-range [%]
    rGradient    : REAL;   // 轴向梯度 [%] / Axial gradient [%]
    nWorstPos    : INT;    // 最差舟位 / Worst boat position
    rWorstDevPct : REAL;   // 最差偏差 [%] / Worst deviation [%]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 非法 / Bad
END_VAR
VAR
    rMin : REAL;   // 最小 [nm] / Min [nm]
    rMax : REAL;   // 最大 [nm] / Max [nm]
    rSum : REAL;   // 和 [nm] / Sum [nm]
    rDev : REAL;   // 偏差 [-] / Deviation
    rAbs : REAL;   // 绝对偏差 [-] / Absolute deviation
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_N     : REAL := 5.0;      // 舟位数 [ea] / Boat position count
    DL_NEAR  : REAL := 0.8;      // 接近限值系数 [-] / Near-limit factor
END_VAR

// 段 1｜预置
FC_DL_PvCellLpcvdBoatUniformityCalc := -1.0;
rMeanThk := 0.0;
rHalfRange := 0.0;
rGradient := 0.0;
nWorstPos := 0;
rWorstDevPct := 0.0;
nLevel := 0;
bBad := FALSE;
rMin := 0.0;
rMax := 0.0;
rSum := 0.0;
rDev := 0.0;
rAbs := 0.0;

// 段 2｜非有限拦截
IF NOT (rBoat1ThkNm > -DL_BIG AND rBoat1ThkNm < DL_BIG)
   OR NOT (rBoat2ThkNm > -DL_BIG AND rBoat2ThkNm < DL_BIG)
   OR NOT (rBoat3ThkNm > -DL_BIG AND rBoat3ThkNm < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rBoat4ThkNm > -DL_BIG AND rBoat4ThkNm < DL_BIG)
   OR NOT (rBoat5ThkNm > -DL_BIG AND rBoat5ThkNm < DL_BIG)
   OR NOT (rTargetThk > -DL_BIG AND rTargetThk < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rUnifLimit > -DL_BIG AND rUnifLimit < DL_BIG)
   OR NOT (rGradLimit > -DL_BIG AND rGradLimit < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rBoat1ThkNm <= 0.0) OR (rBoat2ThkNm <= 0.0) OR (rBoat3ThkNm <= 0.0)
   OR (rBoat4ThkNm <= 0.0) OR (rBoat5ThkNm <= 0.0) THEN
    bBad := TRUE;   // 膜厚为零：该位未成膜或漏测
    nLevel := 2;
    RETURN;
END_IF;
IF (rTargetThk <= 0.0) OR (rUnifLimit <= 0.0) OR (rGradLimit <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜均值与极值
rMin := rBoat1ThkNm;
rMax := rBoat1ThkNm;
IF rBoat2ThkNm < rMin THEN
    rMin := rBoat2ThkNm;
END_IF;
IF rBoat2ThkNm > rMax THEN
    rMax := rBoat2ThkNm;
END_IF;
IF rBoat3ThkNm < rMin THEN
    rMin := rBoat3ThkNm;
END_IF;
IF rBoat3ThkNm > rMax THEN
    rMax := rBoat3ThkNm;
END_IF;
IF rBoat4ThkNm < rMin THEN
    rMin := rBoat4ThkNm;
END_IF;
IF rBoat4ThkNm > rMax THEN
    rMax := rBoat4ThkNm;
END_IF;
IF rBoat5ThkNm < rMin THEN
    rMin := rBoat5ThkNm;
END_IF;
IF rBoat5ThkNm > rMax THEN
    rMax := rBoat5ThkNm;
END_IF;
rSum := rBoat1ThkNm + rBoat2ThkNm + rBoat3ThkNm + rBoat4ThkNm + rBoat5ThkNm;
rMeanThk := rSum / DL_N;
IF rMeanThk <= DL_EPS THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 5｜片间半极差与轴向梯度（带符号：正=上薄，符合前驱体耗尽方向）
rHalfRange := (rMax - rMin) / (2.0 * rMeanThk) * 100.0;
rGradient := (rBoat1ThkNm - rBoat5ThkNm) / rMeanThk * 100.0;

// 段 6｜最差舟位（|偏差| 最大，逐个比绝对值）
nWorstPos := 1;
rDev := rBoat1ThkNm - rTargetThk;
rWorstDevPct := rDev / rTargetThk * 100.0;
rAbs := ABS(rDev);
rDev := rBoat2ThkNm - rTargetThk;
IF ABS(rDev) > rAbs THEN
    rAbs := ABS(rDev);
    rWorstDevPct := rDev / rTargetThk * 100.0;
    nWorstPos := 2;
END_IF;
rDev := rBoat3ThkNm - rTargetThk;
IF ABS(rDev) > rAbs THEN
    rAbs := ABS(rDev);
    rWorstDevPct := rDev / rTargetThk * 100.0;
    nWorstPos := 3;
END_IF;
rDev := rBoat4ThkNm - rTargetThk;
IF ABS(rDev) > rAbs THEN
    rAbs := ABS(rDev);
    rWorstDevPct := rDev / rTargetThk * 100.0;
    nWorstPos := 4;
END_IF;
rDev := rBoat5ThkNm - rTargetThk;
IF ABS(rDev) > rAbs THEN
    rAbs := ABS(rDev);
    rWorstDevPct := rDev / rTargetThk * 100.0;
    nWorstPos := 5;
END_IF;

// 段 7｜判级：极差与梯度是两类不同的失效，任一超限都要报
IF rHalfRange > rUnifLimit THEN
    nLevel := 2;
ELSIF rHalfRange > rUnifLimit * DL_NEAR THEN
    nLevel := 1;
END_IF;
IF (rGradient > rGradLimit) OR (rGradient < -rGradLimit) THEN
    nLevel := 2;
END_IF;

FC_DL_PvCellLpcvdBoatUniformityCalc := rMeanThk;
END_FUNCTION
