(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoatingPanSprayRateCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药包衣喷雾与热平衡
 * 功能 (Function)       :
 *   由喷液速率反算蒸发负荷与所需热风量，并校核现有风量是否够用。
 *   ① 蒸发的是**溶剂**（水或有机溶剂），不是溶液总量，热量账要按 (1−固含量) 算；
 *   ② 热风量的分母是 ρ·cp·ΔT，ΔT 取“进风−排风”，用“进风−室温”会把需求风量
 *      低估一半以上，现场表现为片床越喷越湿；
 *   ③ 溶剂为有机类时须另加爆炸下限校核（本件只出风量，不做 LEL，避免越界承诺）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《药品生产质量管理规范》
 *                         （2010 修订）附录一第 8 章（喷雾速率与片床温度联控）；
 *                         传热学基本式 Q=m·Δh 与 Q=ρ·cp·V̇·ΔT；设备手册典型
 *                         水蒸气化潜热 2400 kJ/kg（60 °C）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 风量为体积流量（工况），不折算标况
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rSprayGmin    : 总喷液速率 g/min（多枪求和）
//   rSolidsPct    : 包衣液固含量 %
//   rLatentKjKg   : 溶剂汽化潜热 kJ/kg（水 60 °C 约 2360；乙醇约 850）
//   rAirflowM3h   : 现有热风量 m³/h
//   rRhoAir       : 热风密度 kg/m³（60 °C 约 1.06）
//   rCpKjKgK      : 热风比热 kJ/(kg·K)（约 1.01）
//   rTinC/rToutC  : 进风 / 排风温度 °C
// 输出：
//   rEvapKgH      : 蒸发量 kg/h
//   rHeatKw       : 蒸发所需热功率 kW
//   rAirflowReqM3h: 满足 ΔT 所需最小风量 m³/h
//   bEnough       : 现有风量是否 ≥ 需求的 1.1 倍
// 计算口径 / formula:
//   evap = spray(g/min)/1000×60×(1−solids/100)
//   Q(kW) = evap(kg/h)×latent(kJ/kg)/3600
//   V̇(m³/h) = Q×3600 / (ρ·cp·ΔT)
// 调用示例 / usage:
//   bOk := FC_DL_CoatingPanSprayRateCalc(rSprayGmin := 180.0, rSolidsPct := 10.0,
//            rLatentKjKg := 2360.0, rAirflowM3h := 2200.0, rRhoAir := 1.06,
//            rCpKjKgK := 1.01, rTinC := 65.0, rToutC := 48.0,
//            rEvapKgH => rE, rHeatKw => rQ, bEnough => bEn);
// 扫描周期 / 每 500 ms..1 s 校核一次；用于喷雾量联锁时应更快
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CoatingPanSprayRateCalc : BOOL
VAR_INPUT
    rSprayGmin    : REAL;
    rSolidsPct    : REAL;
    rLatentKjKg   : REAL;
    rAirflowM3h   : REAL;
    rRhoAir       : REAL;
    rCpKjKgK      : REAL;
    rTinC         : REAL;
    rToutC        : REAL;
END_VAR
VAR_OUTPUT
    rEvapKgH       : REAL;
    rHeatKw        : REAL;
    rAirflowReqM3h : REAL;
    bEnough        : BOOL;
    nErr           : INT;   // 0 正常 / 1 喷速非法 / 2 固含量非法 / 3 潜热非法 / 4 物性非法 / 5 温差不足
END_VAR
VAR
    rDt : REAL;
END_VAR

// 段 1｜预置
rEvapKgH := 0.0;
rHeatKw := 0.0;
rAirflowReqM3h := 0.0;
bEnough := FALSE;
nErr := 0;

// 段 2｜守卫
IF (rSprayGmin < 0.0) OR (rSprayGmin > 5000.0) THEN
    nErr := 1;
    FC_DL_CoatingPanSprayRateCalc := FALSE;
    RETURN;
END_IF;
IF (rSolidsPct < 0.0) OR (rSolidsPct > 60.0) THEN
    nErr := 2;
    FC_DL_CoatingPanSprayRateCalc := FALSE;
    RETURN;
END_IF;
IF (rLatentKjKg < 100.0) OR (rLatentKjKg > 3000.0) THEN
    nErr := 3;
    FC_DL_CoatingPanSprayRateCalc := FALSE;
    RETURN;
END_IF;
IF (rRhoAir <= 0.0) OR (rCpKjKgK <= 0.0) OR (rAirflowM3h < 0.0) THEN
    nErr := 4;
    FC_DL_CoatingPanSprayRateCalc := FALSE;
    RETURN;
END_IF;
rDt := rTinC - rToutC;
IF rDt <= 2.0 THEN
    // 温差过小：风量需求趋于无穷，这是传感器错位或热风未开，不是可算工况
    nErr := 5;
    FC_DL_CoatingPanSprayRateCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜蒸发量（只算溶剂）
rEvapKgH := rSprayGmin / 1000.0 * 60.0 * (1.0 - rSolidsPct / 100.0);

// 段 4｜热功率
rHeatKw := rEvapKgH * rLatentKjKg / 3600.0;

// 段 5｜所需风量（分母用 ρ·cp·ΔT）
rAirflowReqM3h := (rHeatKw * 3600.0) / (rRhoAir * rCpKjKgK * rDt);

// 段 6｜余量判据
IF rAirflowReqM3h <= 0.0 THEN
    bEnough := TRUE;
ELSIF rAirflowM3h >= (rAirflowReqM3h * 1.1) THEN
    bEnough := TRUE;
END_IF;
FC_DL_CoatingPanSprayRateCalc := TRUE;
END_FUNCTION
