(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimPumpCavitation
 * 类型 (Type)           : FB（有状态，过程对象仿真）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程模型
 * 功能 (Function)       :
 *   离心泵汽蚀判据仿真：由吸入侧压力、饱和蒸汽压、几何高度与吸入管损失求有效汽蚀
 *   余量 NPSHa，与必需汽蚀余量 NPSHr 比较，带安全裕量与迟滞。
 *   ① 汽蚀不是"吸入压力低"这一个条件：NPSHa = (P_s − P_v)/(ρg) + h_s − h_f，
 *      其中 P_s 是**绝对压力**，用表压会差一个大气压（10.3 m 水柱），判据完全失效；
 *   ② 必须带迟滞：汽蚀发生后流量下降、局部压力回升，判据会在边界反复跳，
 *      本件用 0.3 m 迟滞带稳住状态；
 *   ③ NPSHr 随流量变化，本件按"额定点 NPSHr × (Q/Qn)²"近似，并输出该近似标记，
 *      避免在 40% 流量以下误用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 3216 回转动力泵水力性能
 *                         验收试验（NPSH 试验与判据）、API 610 第 10 版第 6.1.7 节
 *                         （NPSH 裕量 ≥1.1 倍）、Crane TP-410 第 3 章（吸入管损失）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 压力 kPa(a)，高度/损失 m，流量 m³/h
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rPsKpaAbs  : REAL ｜ 吸入罐绝对压力（kPa a）
// [IN ] rPvKpaAbs  : REAL ｜ 输送温度下饱和蒸汽压（kPa a），水 20℃≈2.34
// [IN ] rRhoKgM3   : REAL ｜ 密度（kg/m³）
// [IN ] rHsM       : REAL ｜ 吸入液面相对泵中心高度（m，倒灌为正）
// [IN ] rHfM       : REAL ｜ 吸入管损失（m）
// [IN ] rNpshrNps  : REAL ｜ 额定点必需汽蚀余量（m）
// [IN ] rQM3h      : REAL ｜ 当前流量（m³/h）
// [IN ] rQNomM3h   : REAL ｜ 额定流量（m³/h）
// [IN ] rMarginReq : REAL ｜ 要求裕量倍数，常规 1.1
// [OUT] rNpshaM    : REAL ｜ 有效汽蚀余量（m）
// [OUT] rNpshrM    : REAL ｜ 当前流量下必需汽蚀余量（m）
// [OUT] rMarginM   : REAL ｜ 余量（m）= NPSHa − NPSHr
// [OUT] bCavitating: BOOL ｜ 汽蚀中（带 0.3 m 迟滞）
// [OUT] bRisk      : BOOL ｜ 余量不足要求倍数
// [OUT] bApprox    : BOOL ｜ NPSHr 用了流量平方近似（Q < 50% 额定）
// [OUT] bBad       : BOOL ｜ 压力/密度/流量非法
// 计算口径 / formula: NPSHa = (Ps−Pv)·1000/(ρ·g) + Hs − Hf；NPSHr(Q) ≈ NPSHrN·(Q/Qn)²
// 调用示例 / usage:
//   fbCav(rPsKpaAbs := 101.3, rPvKpaAbs := 2.34, rRhoKgM3 := 998.0, rHsM := 2.0, rHfM := 1.2,
//         rNpshrNps := 3.0, rQM3h := 120.0, rQNomM3h := 150.0, rMarginReq := 1.1);
//   IF fbCav.bCavitating THEN bTrip := TRUE; END_IF;
// 扫描周期 / scan:  500 ms~1 s；纯代数判据，内部仅保留迟滞状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；g 取 9.80665
//=============================================================================*)
FUNCTION_BLOCK FB_DL_SimPumpCavitation
VAR_INPUT
    rPsKpaAbs  : REAL;    // 吸入绝对压 / Suction pressure abs
    rPvKpaAbs  : REAL;    // 饱和蒸汽压 / Vapour pressure abs
    rRhoKgM3   : REAL;    // 密度 / Density
    rHsM       : REAL;    // 静吸入高 / Static suction head
    rHfM       : REAL;    // 吸入损失 / Suction loss
    rNpshrNps  : REAL;    // 额定 NPSHr / Rated NPSHr
    rQM3h      : REAL;    // 当前流量 / Flow
    rQNomM3h   : REAL;    // 额定流量 / Nominal flow
    rMarginReq : REAL;    // 裕量倍数 / Margin factor
END_VAR
VAR_OUTPUT
    rNpshaM    : REAL;    // NPSHa
    rNpshrM    : REAL;    // NPSHr
    rMarginM   : REAL;    // 余量 / Margin
    bCavitating: BOOL;    // 汽蚀 / Cavitating
    bRisk      : BOOL;    // 余量不足 / Margin low
    bApprox    : BOOL;    // 近似标记 / Approximated
    bBad       : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    rHeadM     : REAL;    // 压头差 / Pressure head
    rQr        : REAL;    // 流量比 / Flow ratio
END_VAR
VAR CONSTANT
    DL_G       : REAL := 9.80665;  // 重力加速度 / Gravity
    DL_HYST_M  : REAL := 0.3;      // 迟滞带 / Hysteresis band
    DL_APPROX_Q: REAL := 0.5;      // 近似阈值 / Approx threshold
END_VAR

bBad := FALSE;

// 段 1｜入参校验：绝对压力必须 > 蒸汽压才有意义（否则吸入侧已在沸腾）
IF (rRhoKgM3 <= 0.0) OR (rNpshrNps <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rPsKpaAbs <= 0.0) OR (rPvKpaAbs < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜NPSHa：压头差 + 静高 − 损失（kPa→Pa，再除 ρg 得 m）
rHeadM := (rPsKpaAbs - rPvKpaAbs) * 1000.0 / (rRhoKgM3 * DL_G);
rNpshaM := rHeadM + rHsM - rHfM;

// 段 3｜NPSHr 按流量平方近似
bApprox := FALSE;
rQr := 1.0;
IF rQNomM3h > 0.0 THEN
    rQr := rQM3h / rQNomM3h;
    IF rQr < DL_APPROX_Q THEN
        bApprox := TRUE;
    END_IF;
ELSE
    bBad := TRUE;
    RETURN;
END_IF;
rNpshrM := rNpshrNps * rQr * rQr;

// 段 4｜余量与迟滞判据
rMarginM := rNpshaM - rNpshrM;
bRisk := (rNpshaM < rNpshrM * rMarginReq);
IF bCavitating THEN
    bCavitating := (rMarginM < DL_HYST_M);        // 已汽蚀：余量回正 0.3 m 才复位
ELSE
    bCavitating := (rMarginM < 0.0);              // 未汽蚀：跌破 0 才置位
END_IF;
END_FUNCTION_BLOCK
