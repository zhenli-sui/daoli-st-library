(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineAirflowDemandCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·矿山井下通风
 * 功能 (Function)       :
 *   矿井需风量按三判据分别计算后取大值：① 按同时工作人数（规程 4 m³/min·人）；
 *   ② 按瓦斯涌出量稀释（另件细算，此处用给定浓度反推）；③ 按最低风速（巷道光面
 *   最低 0.15 m/s，采场 0.25 m/s）折算的体积流量。
 *   ① 三者不可相加——它们是"满足任一即可"的下限，相加会把风量放大 2~3 倍，
 *      主扇选型直接过量，且风速超限引起粉尘飞扬；
 *   ② 最低风速判据必须按「净断面」而非「掘进断面」：锚喷支护占用断面 8~15%，
 *      用掘进断面会把需求少算一成；
 *   ③ 体积需风量按质量守恒反比于密度：Q_loc = Q_std × (ρ_std/ρ_loc)，
 *      即除以密度比而不是乘——方向写反会让高原风量偏小、深井偏大。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《煤矿安全规程》(2016) 第 135~138 条
 *                         （需风量计算与最低风速）；《金属非金属矿山安全规程》
 *                         GB 16423-2020 第 6.4 节（井下通风）；通风网络理论基础见
 *                         王德明《矿井通风与安全》第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 风量单位 m³/min；断面 m²；风速 m/s
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nHeadcount   : INT  ｜ 同时工作最多人数
// [IN ] rMethaneFlow : REAL ｜ 瓦斯涌出量 m³/min（绝对量，非浓度）
// [IN ] rMethLimit   : REAL ｜ 允许浓度 %（回风 1.0，工作面 0.8 取严）
// [IN ] rMethIntake  : REAL ｜ 入风流瓦斯浓度 %
// [IN ] rNetArea     : REAL ｜ 巷道净断面 m²（已扣除支护）
// [IN ] rMinVelocity : REAL ｜ 最低风速 m/s（岩巷 0.15、采场 0.25）
// [IN ] rDensityRatio: REAL ｜ ρ_现场/ρ_标准（标准 1.0；深井压缩 >1，高原稀薄 <1）
// [OUT] rByCrew     : REAL ｜ 按人数 m³/min
// [OUT] rByMethane  : REAL ｜ 按瓦斯 m³/min
// [OUT] rByVelocity : REAL ｜ 按最低风速 m³/min
// [OUT] rDemand     : REAL ｜ 取大后的需风量 m³/min
// [OUT] nCriterion  : INT  ｜ 1=人数 2=瓦斯 3=风速
// [OUT] bBad        : BOOL ｜ 入参非法
// [RET] 可用        : BOOL（非 bBad）
// 计算口径 / formula: 人数 4·N；瓦斯 = Qg*100/(Clim-Cintake)*1.5(不均衡系数)；
//                     风速 = v*S*60；最终取三者最大再乘密度修正
// 调用示例 / usage:
//   bOk := FC_DL_MineAirflowDemandCalc(nHeadcount := 28, rMethaneFlow := 3.2,
//            rMethLimit := 0.8, rMethIntake := 0.02, rNetArea := 12.5,
//            rMinVelocity := 0.25, rDensityRatio := 1.05,
//            rByCrew => rC, rByMethane => rM, rByVelocity => rV,
//            rDemand => rD, nCriterion => nCr, bBad => bB);
// 扫描周期 / scan:  通风设计阶段算一次；采掘面推进 50 m 或人数变化时重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MineAirflowDemandCalc : BOOL
VAR_INPUT
    nHeadcount    : INT;    // 同时工作人数 / Crew count
    rMethaneFlow  : REAL;   // 瓦斯涌出 m³/min / Methane emission
    rMethLimit    : REAL;   // 允许浓度 % / Allowable concentration
    rMethIntake   : REAL;   // 入流浓度 % / Intake concentration
    rNetArea      : REAL;   // 净断面 m² / Net section area
    rMinVelocity  : REAL;   // 最低风速 m/s / Minimum velocity
    rDensityRatio : REAL;   // 密度修正 / Density ratio
END_VAR
VAR_OUTPUT
    rByCrew     : REAL;   // 人数判据 / By crew
    rByMethane  : REAL;   // 瓦斯判据 / By methane
    rByVelocity : REAL;   // 风速判据 / By velocity
    rDemand     : REAL;   // 需风量 / Required airflow
    nCriterion  : INT;    // 控制判据 / Governing criterion
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_CREW_M3 : REAL := 4.0;     // 每人 4 m³/min
    DL_UNEVEN  : REAL := 1.5;     // 瓦斯涌出不均衡系数
    DL_SEC_MIN : REAL := 60.0;    // 分/秒
END_VAR

FC_DL_MineAirflowDemandCalc := FALSE;
rByCrew := 0.0; rByMethane := 0.0; rByVelocity := 0.0; rDemand := 0.0;
nCriterion := 0; bBad := FALSE;

// 段 1｜入参校验：浓度差必须为正（否则除零或放大无穷）
IF (nHeadcount < 0) OR (rMethaneFlow < 0.0) OR (rNetArea <= 0.0) OR
   (rMinVelocity < 0.0) OR (rDensityRatio <= 0.0) OR
   (rMethLimit <= rMethIntake) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜三判据分别算，不相加
rByCrew := INT_TO_REAL(nHeadcount) * DL_CREW_M3;

rByMethane := rMethaneFlow * 100.0 / (rMethLimit - rMethIntake) * DL_UNEVEN;

// 风速 × 断面 × 60（m/s → m/min），断面须为净断面
rByVelocity := rMinVelocity * rNetArea * DL_SEC_MIN;

// 段 3｜取大，并记录是谁在控制（便于设计交底）
rDemand := rByCrew;
nCriterion := 1;

IF rByMethane > rDemand THEN
    rDemand := rByMethane;
    nCriterion := 2;
END_IF;

IF rByVelocity > rDemand THEN
    rDemand := rByVelocity;
    nCriterion := 3;
END_IF;

// 段 4｜密度修正：质量守恒要求体积反比于密度 → 除以密度比（不是乘）
rDemand := rDemand / rDensityRatio;

FC_DL_MineAirflowDemandCalc := TRUE;
END_FUNCTION
