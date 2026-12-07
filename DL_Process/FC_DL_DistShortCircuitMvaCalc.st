(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistShortCircuitMvaCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（短路校验）
 * 功能 (Function)       :
 *   10/0.4 kV 配电系统三相短路电流与冲击电流的工程估算，用于开关柜开断能力校核。
 *   从「上级系统短路容量」开始，串入变压器阻抗与电缆（或架空线）阻抗，按 IEC 60909
 *   的等效电压源法取电压系数 c，输出 Ik" / ip / 短路容量，直接与断路器额定开断电流比对。
 *   刻意不算序网与电动机反馈：0.4 kV 侧工程校核里电动机反馈通常按 1.1~1.2 倍留余量，
 *   要精确值必须上短路计算软件，本件只承担「选型是否够」的第一道过滤。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60909-0:2016（等效电压源法、
 *                         电压系数 c、峰值系数 kappa 的 R/X 表达式）、GB/T 15544.1-2013、
 *                         GB 50054 低压配电设计规范（开断能力与热稳定校验）、
 *                         IEC 62271-100 高压开关设备额定短路开断电流；公式自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 阻抗一律折算到变压器低压侧，单位 Ohm；电压单位 kV；
 *                         电流输出 kA；上级短路容量为 0 视为无穷大电源（Z_s ≈ 0）
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula（IEC 60909 等效电压源法，全部折算到低压侧）:
//   Zs = c*V^2 / Ssys                      上级系统阻抗 [Ohm]，Ssys 单位 MVA
//   Zt = uk% /100 * V^2 / Sr               变压器阻抗 [Ohm]（把 uk 全算作电抗，偏保守）
//   Zl = (R + jX) * L                      线路阻抗 [Ohm]，L 单位 km
//   Z  = sqrt((Rs+Rt+Rl)^2 + (Xs+Xt+Xl)^2)
//   Ik = c*V / (sqrt(3)*Z)                 三相短路电流初值 [kA]（V 用 kV 时结果即 kA）
//   ip = kappa*sqrt(2)*Ik，kappa = 1.02 + 0.98*exp(-3*R/X)
// 调用示例 / usage:
//   rIk := FC_DL_DistShortCircuitMvaCalc(rSysMva := 200.0, rTrafoKva := 1250.0,
//            rTrafoUkPct := 6.0, rLineKm := 0.12, rLineROhmKm := 0.32, rLineXOhmKm := 0.08,
//            rVnomKv := 0.4, rBreakerKa := 50.0, rZtotalOhm => rZ, rIkKa => rI,
//            rPeakKa => rIp, rScMva => rSc, bBreakerAdequate => bOk, bThermalOk => bTh);
// 扫描周期 / 按需（设计校核或运行方式变更时一次计算，不周期执行）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸；数值需与短路计算软件抽样比对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistShortCircuitMvaCalc : REAL
VAR_INPUT
    rSysMva       : REAL;  // 上级系统短路容量 [MVA]，0 = 无穷大电源
    rTrafoKva     : REAL;  // 变压器容量 [kVA]
    rTrafoUkPct   : REAL;  // 阻抗电压 [%]
    rLineKm       : REAL;  // 线路长度 [km]
    rLineROhmKm   : REAL;  // 线路电阻 [Ohm/km]
    rLineXOhmKm   : REAL;  // 线路电抗 [Ohm/km]
    rVnomKv       : REAL;  // 低压侧额定电压 [kV]
    rBreakerKa    : REAL;  // 断路器额定短路开断电流 [kA]
END_VAR
VAR_OUTPUT
    rZtotalOhm : REAL;  // 总短路阻抗模 [Ohm]
    rIkKa      : REAL;  // 三相短路电流初值 Ik" [kA]
    rPeakKa    : REAL;  // 峰值短路电流 ip [kA]
    rScMva     : REAL;  // 短路容量 [MVA]
    bBreakerAdequate : BOOL;  // TRUE = 开断能力足够
    bThermalOk : BOOL;        // TRUE = 峰值未超断路器额定峰值（2.5 倍 Ik 惯例）
END_VAR
VAR CONSTANT
    DL_C    : REAL := 1.1;    // 电压系数 c（低压侧，IEC 60909 表 1）
    DL_RT   : REAL := 0.10;   // 变压器电阻占阻抗比（配电变压器典型 0.1）
    DL_EPS  : REAL := 0.0001;
    DL_2P5  : REAL := 2.5;
    DL_S3   : REAL := 1.7320508;   // sqrt(3)
END_VAR
VAR
    rV2       : REAL;
    rRs       : REAL;
    rXs       : REAL;
    rRt       : REAL;
    rXt       : REAL;
    rRl       : REAL;
    rXl       : REAL;
    rR        : REAL;
    rX        : REAL;
    rZ        : REAL;
    rKappa    : REAL;
END_VAR

// 段 1｜预置
rZtotalOhm := 0.0;
rIkKa := 0.0;
rPeakKa := 0.0;
rScMva := 0.0;
bBreakerAdequate := FALSE;
bThermalOk := FALSE;

IF (rVnomKv > DL_EPS) THEN
    rV2 := rVnomKv * rVnomKv;

    // 段 2｜上级系统阻抗（容量 0 视为无穷大电源，直接给 0 阻抗）
    IF rSysMva > DL_EPS THEN
        rXs := DL_C * rV2 / rSysMva;
    ELSE
        rXs := 0.0;
    END_IF;
    rRs := 0.0;

    // 段 3｜变压器阻抗（uk 全算电抗，电阻按 10% 分，偏保守抬高总阻抗模）
    IF rTrafoKva > DL_EPS THEN
        rZ := rTrafoUkPct / 100.0 * rV2 / (rTrafoKva / 1000.0);
    ELSE
        rZ := 0.0;
    END_IF;
    rRt := rZ * DL_RT;
    rXt := rZ * SQRT(1.0 - DL_RT * DL_RT);

    // 段 4｜线路阻抗
    rRl := rLineROhmKm * rLineKm;
    rXl := rLineXOhmKm * rLineKm;

    // 段 5｜合成与短路电流
    rR := rRs + rRt + rRl;
    rX := rXs + rXt + rXl;
    rZ := SQRT(rR * rR + rX * rX);
    rZtotalOhm := rZ;

    IF rZ > DL_EPS THEN
        rIkKa := DL_C * rVnomKv / (DL_S3 * rZ);
        rScMva := DL_S3 * rVnomKv * rIkKa;
        IF rR > DL_EPS THEN
            rKappa := 1.02 + 0.98 * EXP(-3.0 * rR / rX);
        ELSE
            rKappa := 2.0;   // 纯感性极限
        END_IF;
    END_IF;

    // 段 6｜峰值与校核（峰值出现在 kappa*sqrt2*Ik，kappa 上界 2.0 → 2.83*Ik）
    rPeakKa := rKappa * SQRT(2.0) * rIkKa;
    IF (rBreakerKa > DL_EPS) THEN
        bBreakerAdequate := rIkKa <= rBreakerKa;
    END_IF;
    bThermalOk := rPeakKa <= (rBreakerKa * DL_2P5);
END_IF;

FC_DL_DistShortCircuitMvaCalc := rIkKa;
END_FUNCTION
