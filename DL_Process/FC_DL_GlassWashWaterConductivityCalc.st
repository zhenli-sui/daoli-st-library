(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassWashWaterConductivityCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·玻璃深加工（清洗漂洗）
 * 功能 (Function)       : 末级漂洗槽电导率稳态预测与所需补水量反算。清洗段的盐分只有
 *                         两个出口：随玻璃带出（drag-out）与随补水稀释；蒸发只走水不走盐。
 *                         稳态时 进盐量=出盐量，可解出槽液电导率。工程上真正要回答的是
 *                         "要达到限值还需补多少水"，故本件同时给反算式：补水率不足时
 *                         槽液会持续爬升，靠加水冲洗是唯一手段（不是换滤芯）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 15763.2 清洗段水质要求与
 *                         漂洗槽盐平衡（Qin·Cin=Qout·Cout）；反算式与分级为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 电导率 µS/cm，流量 L/h。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCondInUs      : REAL ｜ 入槽带液电导率 µS/cm（上一级浓度）
// [IN   ] rCondMakeupUs  : REAL ｜ 补水自身电导率 µS/cm
// [IN   ] rMakeupLph     : REAL ｜ 当前补水流量 L/h
// [IN   ] rDragLph       : REAL ｜ 随玻璃带出流量 L/h
// [IN   ] rLimitUs       : REAL ｜ 槽液电导率限值 µS/cm
// [OUT  ] rPredCondUs    : REAL ｜ 稳态电导率预测 µS/cm
// [OUT  ] rNeedMakeupLph : REAL ｜ 达标所需补水 L/h
// [OUT  ] nLevel         : INT  ｜ 0 达标 1 临界 2 超限
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 稳态电导率     : REAL ｜ µS/cm，非法时返回 -1.0
// 计算口径 / formula: C=(Qm·Cm+Qd·Cin)/(Qm+Qd)；Qm需=Qd(Cin−Climit)/(Climit−Cm)
// 调用示例 / usage:
//   rC := FC_DL_GlassWashWaterConductivityCalc(rCondInUs := 180.0, rCondMakeupUs := 12.0,
//           rMakeupLph := 40.0, rDragLph := 25.0, rLimitUs := 50.0,
//           rPredCondUs => rP, rNeedMakeupLph => rQ, nLevel => nLv, bBad => bB);
// 扫描周期 / 慢周期（10~30 s，电导率本身有大滞后；不建议每毫秒调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；单级漂洗口径，多级串联按级倒序逐级调用
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GlassWashWaterConductivityCalc : REAL
VAR_INPUT
    rCondInUs     : REAL;   // 入槽浓度 [uS/cm] / Incoming conductivity [uS/cm]
    rCondMakeupUs : REAL;   // 补水浓度 [uS/cm] / Makeup conductivity [uS/cm]
    rMakeupLph    : REAL;   // 补水流量 [L/h] / Makeup flow [L/h]
    rDragLph      : REAL;   // 带出流量 [L/h] / Drag-out flow [L/h]
    rLimitUs      : REAL;   // 限值 [uS/cm] / Conductivity limit [uS/cm]
END_VAR
VAR_OUTPUT
    rPredCondUs    : REAL;   // 稳态预测 [uS/cm] / Predicted steady state [uS/cm]
    rNeedMakeupLph : REAL;   // 所需补水 [L/h] / Required makeup [L/h]
    nLevel         : INT;    // 等级 / Level
    bBad           : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rDenom : REAL;   // 稀释分母 [L/h] / Dilution denominator [L/h]
    rNum   : REAL;   // 进盐分子 [uS*L/h] / Salt load [uS*L/h]
    rDiff  : REAL;   // 限值减补水浓度 [uS/cm] / Margin [uS/cm]
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS  : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_CRIT : REAL := 0.8;      // 临界系数 [-] / Critical factor
END_VAR

// 段 1｜预置
FC_DL_GlassWashWaterConductivityCalc := -1.0;
rPredCondUs := 0.0;
rNeedMakeupLph := 0.0;
nLevel := 0;
bBad := FALSE;
rDenom := 0.0;
rNum := 0.0;
rDiff := 0.0;

// 段 2｜非有限拦截
IF NOT (rCondInUs > -DL_BIG AND rCondInUs < DL_BIG)
   OR NOT (rCondMakeupUs > -DL_BIG AND rCondMakeupUs < DL_BIG)
   OR NOT (rMakeupLph > -DL_BIG AND rMakeupLph < DL_BIG)
   OR NOT (rDragLph > -DL_BIG AND rDragLph < DL_BIG)
   OR NOT (rLimitUs > -DL_BIG AND rLimitUs < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：流量非负且不得同时为零（否则无稀释、无带出，稳态无定义）
IF (rCondInUs < 0.0) OR (rCondMakeupUs < 0.0) OR (rMakeupLph < 0.0) OR (rDragLph < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
rDenom := rMakeupLph + rDragLph;
IF rDenom <= DL_EPS THEN
    bBad := TRUE;   // 闭槽静置，不构成漂洗
    RETURN;
END_IF;
IF rLimitUs <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜稳态电导率：进盐 = 补水带入 + 带液带入，按总流量均分
rNum := rMakeupLph * rCondMakeupUs + rDragLph * rCondInUs;
rPredCondUs := rNum / rDenom;

// 段 5｜所需补水反算：令 C=Climit 解 Qm
rDiff := rLimitUs - rCondMakeupUs;
IF rDiff <= DL_EPS THEN
    // 补水本身已超限值，再加多少水都无效，必须换水源
    rNeedMakeupLph := -1.0;
    nLevel := 2;
ELSE
    rNeedMakeupLph := rDragLph * (rCondInUs - rLimitUs) / rDiff;
    IF rNeedMakeupLph < 0.0 THEN
        rNeedMakeupLph := 0.0;   // 入槽浓度本就低于限值，无需额外补水
    END_IF;
END_IF;

// 段 6｜分级
IF nLevel < 2 THEN
    IF rPredCondUs > rLimitUs THEN
        nLevel := 2;
    ELSIF rPredCondUs > rLimitUs * DL_CRIT THEN
        nLevel := 1;
    ELSE
        nLevel := 0;
    END_IF;
END_IF;

FC_DL_GlassWashWaterConductivityCalc := rPredCondUs;
END_FUNCTION
