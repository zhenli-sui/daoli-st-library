(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MachineCoolantFlowBudgetCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床（磨削与精度）
 * 功能 (Function)       :
 *                         冷却液流量热平衡核算。冷却液的首要任务是把切削热带走，流量下限由「热功率 ÷（比热 ×
 *                         密度 × 允许温升）」决定，而不是按机床铭牌的水泵流量凑。允许温升取值直接影响结论：
 *                         取 10 K 与取 5 K，流量要翻一倍；车间常见「加大流量仍然烫手」多半是温升目标定得太松，
 *                         热量实际没有带走，只是被更大的流量稀释了温升读数。本件按热平衡反解最小流量，并给出
 *                         立方每小时口径供泵与管路选型对账。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         《机械加工工艺手册》切削液章（切削热分配与冷却液带走比例）、传热学热平衡
 *                         Q = P/(cp·ρ·ΔT)；水箱容积与循环倍率为独立工程约定。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算与
 *                         标准数学函数，零厂商私有库、零物理地址
 * 接口约定 (Contract)   : 功率 W，温差 K，比热 J/(kg·K)，密度 kg/m3，流量 L/min。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rHeatW     : REAL ｜ 需带走的热功率 W（一般取切削功率的 70%~80%）
// [IN   ] rDeltaTK   : REAL ｜ 允许温升 K（进出口温差）
// [IN   ] rCpJkgK    : REAL ｜ 比热 J/(kg·K)（水基液约 3800）
// [IN   ] rRhoKgm3   : REAL ｜ 密度 kg/m3（水基液约 1020）
// [IN   ] rSafety    : REAL ｜ 安全系数（1.2~1.5）
// [OUT  ] rFlowLpm   : REAL ｜ 最小流量 L/min（含安全系数）
// [OUT  ] rFlowM3h   : REAL ｜ 最小流量 m3/h
// [OUT  ] rFlowKgs   : REAL ｜ 质量流量 kg/s
// [OUT  ] nLevel     : INT  ｜ 0 合法 2 入参非法
// 计算口径 / formula:
//   体积流量 = P / (cp × ρ × ΔT)  [m3/s]
//   rFlowLpm = 体积流量 × 60000 × 安全系数  [L/min]（m3/s → L/min 为 ×60000）
//   rFlowM3h = rFlowLpm × 0.06
//   质量流量 = 体积流量 × ρ  [kg/s]
// 调用示例 / usage:
//   rQ := FC_DL_MachineCoolantFlowBudgetCalc(rHeatW := 4200.0, rDeltaTK := 8.0,
//           rCpJkgK := 3800.0, rRhoKgm3 := 1020.0, rSafety := 1.3,
//           rFlowLpm => rLpm, rFlowM3h => rM3h, rFlowKgs => rKgs, nLevel => nLv);
// 扫描周期 / 事件触发（工艺变更/泵选型时核算一次）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 REAL 有效位约 7 位，微米级量值比较须留余量，不用等号判
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MachineCoolantFlowBudgetCalc : REAL
VAR_INPUT
    rHeatW   : REAL;   // 需带走热功率 [W] / Heat to remove
    rDeltaTK : REAL;   // 允许温升 [K] / Allowed temperature rise
    rCpJkgK  : REAL;   // 比热 [J/(kg*K)] / Specific heat
    rRhoKgm3 : REAL;   // 密度 [kg/m3] / Density
    rSafety  : REAL;   // 安全系数 [-] / Safety factor
END_VAR
VAR_OUTPUT
    rFlowLpm : REAL;   // 流量 [L/min] / Flow
    rFlowM3h : REAL;   // 流量 [m3/h] / Flow
    rFlowKgs : REAL;   // 质量流量 [kg/s] / Mass flow
    nLevel   : INT;    // 等级 / Level
END_VAR
VAR CONSTANT
    DL_BIG  : REAL := 1.0E12;    // 非有限闸 [-] / Finiteness gate
    DL_LPM  : REAL := 60000.0;   // m3/s 折 L/min [-] / to L per min
    DL_M3H  : REAL := 0.06;      // L/min 折 m3/h [-] / to m3 per h
END_VAR
VAR
    rVolM3s : REAL;   // 体积流量 [m3/s] / Volumetric flow
END_VAR

// 段 1｜预置
FC_DL_MachineCoolantFlowBudgetCalc := 0.0;
rFlowLpm := 0.0;
rFlowM3h := 0.0;
rFlowKgs := 0.0;
nLevel := 0;
rVolM3s := 0.0;

// 段 2｜非有限拦截
IF NOT (rHeatW > -DL_BIG AND rHeatW < DL_BIG)
   OR NOT (rDeltaTK > -DL_BIG AND rDeltaTK < DL_BIG) THEN
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rCpJkgK > -DL_BIG AND rCpJkgK < DL_BIG)
   OR NOT (rRhoKgm3 > -DL_BIG AND rRhoKgm3 < DL_BIG) THEN
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rSafety > -DL_BIG AND rSafety < DL_BIG) THEN
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸（温升为零即流量无穷；物性参数须为正）
IF (rDeltaTK <= 0.0) OR (rCpJkgK <= 0.0) OR (rRhoKgm3 <= 0.0) THEN
    nLevel := 2;
    RETURN;
END_IF;
IF (rHeatW < 0.0) OR (rSafety < 1.0) THEN
    nLevel := 2;    // 负热功率无物理意义；安全系数小于 1 等于不留余量
    RETURN;
END_IF;

// 段 4｜体积流量与两种口径
rVolM3s := rHeatW / (rCpJkgK * rRhoKgm3 * rDeltaTK) * rSafety;
rFlowLpm := rVolM3s * DL_LPM;
rFlowM3h := rFlowLpm * DL_M3H;

// 段 5｜最小质量流量（不含安全系数，供泵特性曲线与换热器选型对账）
rFlowKgs := rHeatW / (rCpJkgK * rDeltaTK);

FC_DL_MachineCoolantFlowBudgetCalc := rFlowLpm;
END_FUNCTION
