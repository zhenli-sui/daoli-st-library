(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FluidBedAirflowPerKgCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药流化床流化校核
 * 功能 (Function)       :
 *   由批重与实测风量算单位风量，并用 Ergun 层流简化式反算最小流化速度 Umf，
 *   判断当前风量是否真的把床层流化起来了。
 *   ① 单位风量 m³/(h·kg) 是放大与批间比较的口径，但**不能单独作为流化判据**：
 *      同风量下细粉床与大颗粒床的 Umf 差 4 倍以上；
 *   ② Umf 用层流项（Ergun 第一项）即可，湍流项在 Umf 附近的贡献通常 <5%，
 *      但球度 φ 的平方进公式，φ 从 0.8 误取 1.0 会让 Umf 高估 36%；
 *   ③ 表观风速必须用**空床截面**算，用布风板开孔面积算会高估 5~10 倍。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Ergun S.（1952）Chem. Eng.
 *                         Prog. 48:89 层流项；Wen & Yu (1966) AIChE J. 12:610
 *                         最小流化速度判据；《化学工程手册》第 21 篇流化床 4.2 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 全部为 SI 单位（m、kg、s、Pa），不接收 mm 与 µm
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rAirflowM3h : 实测进风量（标准状态折算到床层工况）m³/h
//   rBatchKg    : 批重（干物料）kg
//   rBedDiaM    : 床层直径（空床截面）m
//   rParticleM  : 颗粒平均粒径 m（如 200 µm = 2.0E-4）
//   rRhoP       : 颗粒真密度 kg/m³
//   rRhoG       : 气体密度 kg/m³（60 °C 空气约 1.06）
//   rMu         : 气体动力黏度 Pa·s（60 °C 空气约 2.0E-5）
//   rEps        : 床层空隙率 0.30..0.55
// 输出：
//   rAirPerKg : 单位风量 m³/(h·kg)
//   rVel      : 表观风速 m/s
//   rUmf      : 最小流化速度 m/s
//   bFluidized: 表观风速是否 ≥ 1.2×Umf（留 20% 余量）
// 计算口径 / formula:
//   A = π·D²/4 ；v = Q/3600/A
//   Umf = dp²(ρp−ρg)g·ε³·φ² / (150·μ·(1−ε))，φ=0.8 → φ²=0.64
// 调用示例 / usage:
//   bOk := FC_DL_FluidBedAirflowPerKgCalc(rAirflowM3h := 1800.0, rBatchKg := 300.0,
//            rBedDiaM := 0.9, rParticleM := 2.0E-4, rRhoP := 1400.0,
//            rRhoG := 1.06, rMu := 2.0E-5, rEps := 0.40,
//            rAirPerKg => rQ, rVel => rV, rUmf => rU, bFluidized => bF);
// 扫描周期 / 每 1 s 校核一次即可；用于联锁时建议 500 ms
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FluidBedAirflowPerKgCalc : BOOL
VAR_INPUT
    rAirflowM3h : REAL;
    rBatchKg    : REAL;
    rBedDiaM    : REAL;
    rParticleM  : REAL;
    rRhoP       : REAL;
    rRhoG       : REAL;
    rMu         : REAL;
    rEps        : REAL;
END_VAR
VAR_OUTPUT
    rAirPerKg   : REAL;
    rVel        : REAL;
    rUmf        : REAL;
    bFluidized  : BOOL;
    nErr        : INT;   // 0 正常 / 1 风量非法 / 2 批重非法 / 3 直径非法 / 4 粒径非法 / 5 物性非法 / 6 空隙率非法
END_VAR
VAR
    rArea : REAL;
    rNum  : REAL;
    rDen  : REAL;
    rEps3 : REAL;
END_VAR

// 段 1｜预置
rAirPerKg := 0.0;
rVel := 0.0;
rUmf := 0.0;
bFluidized := FALSE;
nErr := 0;

// 段 2｜守卫
IF rAirflowM3h < 0.0 THEN
    nErr := 1;
    FC_DL_FluidBedAirflowPerKgCalc := FALSE;
    RETURN;
END_IF;
IF rBatchKg <= 0.0 THEN
    nErr := 2;
    FC_DL_FluidBedAirflowPerKgCalc := FALSE;
    RETURN;
END_IF;
IF rBedDiaM <= 0.0 THEN
    nErr := 3;
    FC_DL_FluidBedAirflowPerKgCalc := FALSE;
    RETURN;
END_IF;
IF (rParticleM <= 0.0) OR (rParticleM > 0.05) THEN
    nErr := 4;
    FC_DL_FluidBedAirflowPerKgCalc := FALSE;
    RETURN;
END_IF;
IF (rRhoP <= 0.0) OR (rRhoG <= 0.0) OR (rMu <= 0.0) OR (rRhoP <= rRhoG) THEN
    nErr := 5;
    FC_DL_FluidBedAirflowPerKgCalc := FALSE;
    RETURN;
END_IF;
IF (rEps <= 0.0) OR (rEps >= 1.0) THEN
    nErr := 6;
    FC_DL_FluidBedAirflowPerKgCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜单位风量与表观风速（空床截面）
rAirPerKg := rAirflowM3h / rBatchKg;
rArea := 3.14159265 * rBedDiaM * rBedDiaM / 4.0;
rVel := rAirflowM3h / 3600.0 / rArea;

// 段 4｜最小流化速度（Ergun 层流项，φ=0.8）
rEps3 := rEps * rEps * rEps;
rNum := rParticleM * rParticleM * (rRhoP - rRhoG) * 9.80665 * rEps3 * 0.64;
rDen := 150.0 * rMu * (1.0 - rEps);
IF rDen <= 0.0 THEN
    nErr := 6;
    FC_DL_FluidBedAirflowPerKgCalc := FALSE;
    RETURN;
END_IF;
rUmf := rNum / rDen;

// 段 5｜判据（20% 余量，贴着 Umf 运行会局部死床）
IF rVel >= (rUmf * 1.2) THEN
    bFluidized := TRUE;
END_IF;
FC_DL_FluidBedAirflowPerKgCalc := TRUE;
END_FUNCTION
