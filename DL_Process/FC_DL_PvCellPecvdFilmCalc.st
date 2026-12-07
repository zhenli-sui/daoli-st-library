(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvCellPecvdFilmCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏（电池片镀膜 / PECVD）
 * 功能 (Function)       : PECVD 氮化硅减反射膜的三项联判：膜厚、折射率、片内均匀性。
 *                         这三项不是并列关系——减反射要求光学厚度满足四分之一波长
 *                         条件 d = λ/(4n)，所以膜厚与折射率是"乘积耦合"：n 从 2.05
 *                         漂到 2.15 时，最佳厚度从 73 nm 掉到 70 nm，这时膜厚仍在
 *                         75±5 nm 的"合格"带里，但光学上已经偏了，反射率上升、
 *                         Isc 掉 0.2~0.3 mA/cm²。只判膜厚达标会放过这类批。
 *                         故本件额外算一个"光学厚度偏差"：把实测 (n×d) 与目标
 *                         (n0×d0) 比，用 ±6% 判级，这一项才是电性能的真实相关量。
 *                         均匀性用五点半极差（与方阻同口径），膜厚不均匀直接表现
 *                         为片内色差与并联失配——但反过来，色差在成品外观检验里
 *                         是必判项，所以均匀性限值比电性能要求更严。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《晶体硅太阳电池制造技术》
 *                         PECVD 氮化硅减反射章（四分之一波长条件）、SEMI 片内
 *                         均匀性口径；光学厚度联判为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 膜厚 nm，折射率无量纲，均匀性 %。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rThk1..rThk5 : REAL ｜ 五点膜厚 nm
// [IN   ] rRI         : REAL ｜ 折射率（633 nm）
// [IN   ] rTargetThk  : REAL ｜ 目标膜厚 nm
// [IN   ] rThkTolPct  : REAL ｜ 膜厚容差 %
// [IN   ] rTargetRI   : REAL ｜ 目标折射率（常 2.05）
// [IN   ] rRITol      : REAL ｜ 折射率容差（绝对量）
// [IN   ] rUnifLimit  : REAL ｜ 均匀性限值 %
// [OUT  ] rMeanThk    : REAL ｜ 平均膜厚 nm
// [OUT  ] rHalfRange  : REAL ｜ 半极差均匀性 %
// [OUT  ] rOptDevPct  : REAL ｜ 光学厚度偏差 %
// [OUT  ] nLevel      : INT  ｜ 0 合格 1 边缘 2 超差或入参非法
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 平均膜厚 nm : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   平均膜厚 = Σ/5；半极差 % = (max−min)/(2×均值)×100
//   光学厚度 = n×d；偏差 % = (n×d − n0×d0)/(n0×d0)×100
//   三项取严判级：膜厚超容差 / 折射率超容差 / 均匀性超限 / 光学厚度超 ±6%
// 调用示例 / usage:
//   rT := FC_DL_PvCellPecvdFilmCalc(rThk1 := 74.0, rThk2 := 77.0, rThk3 := 76.0,
//           rThk4 := 75.0, rThk5 := 78.0, rRI := 2.06, rTargetThk := 75.0,
//           rThkTolPct := 5.0, rTargetRI := 2.05, rRITol := 0.03, rUnifLimit := 6.0,
//           rMeanThk => rMt, rHalfRange => rHr, rOptDevPct => rOd,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批抽测；不参与周期扫描）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  五点固定展开；纯四则
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvCellPecvdFilmCalc : REAL
VAR_INPUT
    rThk1      : REAL;   // 点 1 膜厚 [nm] / Thickness point 1 [nm]
    rThk2      : REAL;   // 点 2 膜厚 [nm] / Thickness point 2 [nm]
    rThk3      : REAL;   // 点 3 膜厚 [nm] / Thickness point 3 [nm]
    rThk4      : REAL;   // 点 4 膜厚 [nm] / Thickness point 4 [nm]
    rThk5      : REAL;   // 点 5 膜厚 [nm] / Thickness point 5 [nm]
    rRI        : REAL;   // 折射率 [-] / Refractive index
    rTargetThk : REAL;   // 目标膜厚 [nm] / Target thickness [nm]
    rThkTolPct : REAL;   // 膜厚容差 [%] / Thickness tolerance [%]
    rTargetRI  : REAL;   // 目标折射率 [-] / Target RI
    rRITol     : REAL;   // 折射率容差 [-] / RI tolerance
    rUnifLimit : REAL;   // 均匀性限值 [%] / Uniformity limit [%]
END_VAR
VAR_OUTPUT
    rMeanThk   : REAL;   // 平均膜厚 [nm] / Mean thickness [nm]
    rHalfRange : REAL;   // 半极差 [%] / Half-range [%]
    rOptDevPct : REAL;   // 光学厚度偏差 [%] / Optical thickness deviation [%]
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 非法 / Bad
END_VAR
VAR
    rMin  : REAL;   // 最小膜厚 [nm] / Min thickness [nm]
    rMax  : REAL;   // 最大膜厚 [nm] / Max thickness [nm]
    rSum  : REAL;   // 和 [nm] / Sum [nm]
    rOpt  : REAL;   // 实测光学厚度 [nm] / Measured optical thickness [nm]
    rOptT : REAL;   // 目标光学厚度 [nm] / Target optical thickness [nm]
    rDev  : REAL;   // 膜厚偏差 % [-] / Thickness deviation [%]
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS    : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_N      : REAL := 5.0;      // 采样点数 [ea] / Sample count
    DL_OPT_T  : REAL := 6.0;      // 光学厚度容差 [%] / Optical thickness tolerance
    DL_NEAR   : REAL := 0.8;      // 接近限值系数 [-] / Near-limit factor
END_VAR

// 段 1｜预置
FC_DL_PvCellPecvdFilmCalc := -1.0;
rMeanThk := 0.0;
rHalfRange := 0.0;
rOptDevPct := 0.0;
nLevel := 0;
bBad := FALSE;
rMin := 0.0;
rMax := 0.0;
rSum := 0.0;
rOpt := 0.0;
rOptT := 0.0;
rDev := 0.0;

// 段 2｜非有限拦截
IF NOT (rThk1 > -DL_BIG AND rThk1 < DL_BIG)
   OR NOT (rThk2 > -DL_BIG AND rThk2 < DL_BIG)
   OR NOT (rThk3 > -DL_BIG AND rThk3 < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rThk4 > -DL_BIG AND rThk4 < DL_BIG)
   OR NOT (rThk5 > -DL_BIG AND rThk5 < DL_BIG)
   OR NOT (rRI > -DL_BIG AND rRI < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rTargetThk > -DL_BIG AND rTargetThk < DL_BIG)
   OR NOT (rThkTolPct > -DL_BIG AND rThkTolPct < DL_BIG)
   OR NOT (rTargetRI > -DL_BIG AND rTargetRI < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rRITol > -DL_BIG AND rRITol < DL_BIG)
   OR NOT (rUnifLimit > -DL_BIG AND rUnifLimit < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸（膜厚与折射率都必须为正，折射率工艺区 1.8~2.4）
IF (rThk1 <= 0.0) OR (rThk2 <= 0.0) OR (rThk3 <= 0.0) OR (rThk4 <= 0.0) OR (rThk5 <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rRI < 1.5) OR (rRI > 2.6) THEN
    bBad := TRUE;   // 越界多为椭偏拟合失败（薄膜过薄或粗糙）
    nLevel := 2;
    RETURN;
END_IF;
IF (rTargetThk <= 0.0) OR (rTargetRI <= 0.0) OR (rUnifLimit <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜均值与极值
rMin := rThk1;
rMax := rThk1;
IF rThk2 < rMin THEN
    rMin := rThk2;
END_IF;
IF rThk2 > rMax THEN
    rMax := rThk2;
END_IF;
IF rThk3 < rMin THEN
    rMin := rThk3;
END_IF;
IF rThk3 > rMax THEN
    rMax := rThk3;
END_IF;
IF rThk4 < rMin THEN
    rMin := rThk4;
END_IF;
IF rThk4 > rMax THEN
    rMax := rThk4;
END_IF;
IF rThk5 < rMin THEN
    rMin := rThk5;
END_IF;
IF rThk5 > rMax THEN
    rMax := rThk5;
END_IF;
rSum := rThk1 + rThk2 + rThk3 + rThk4 + rThk5;
rMeanThk := rSum / DL_N;
IF rMeanThk <= DL_EPS THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
rHalfRange := (rMax - rMin) / (2.0 * rMeanThk) * 100.0;

// 段 5｜光学厚度联判（n×d 才是电性能相关量，单看 d 会放过 n 漂移）
rOpt := rRI * rMeanThk;
rOptT := rTargetRI * rTargetThk;
rOptDevPct := (rOpt - rOptT) / rOptT * 100.0;

// 段 6｜判级（四项取严）
rDev := (rMeanThk - rTargetThk) / rTargetThk * 100.0;
IF (rDev > rThkTolPct) OR (rDev < -rThkTolPct) THEN
    nLevel := 2;
ELSIF (rDev > rThkTolPct * DL_NEAR) OR (rDev < -rThkTolPct * DL_NEAR) THEN
    nLevel := 1;
END_IF;
IF (rRI - rTargetRI > rRITol) OR (rTargetRI - rRI > rRITol) THEN
    nLevel := 2;
END_IF;
IF rHalfRange > rUnifLimit THEN
    nLevel := 2;
ELSIF (rHalfRange > rUnifLimit * DL_NEAR) AND (nLevel < 1) THEN
    nLevel := 1;
END_IF;
IF (rOptDevPct > DL_OPT_T) OR (rOptDevPct < -DL_OPT_T) THEN
    nLevel := 2;
END_IF;

FC_DL_PvCellPecvdFilmCalc := rMeanThk;
END_FUNCTION
