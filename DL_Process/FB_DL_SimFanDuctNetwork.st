(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimFanDuctNetwork
 * 类型 (Type)           : FB（有状态，过程对象仿真）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程模型
 * 功能 (Function)       :
 *   风机—风网联合工况点求解：风机特性 P = P0 − k·Q²，管网阻力 P = R·Q²，
 *   二者交点即实际风量。用于除尘、送风、引风系统的风量仿真与风阀调节验证。
 *   ① 工况点是"解方程"而不是"取风机额定值"：风阀开度变化（R 变）时风量沿风机
 *      曲线移动，直接给额定风量会让仿真对调节毫无响应；
 *   ② 低风量区必须判喘振/失速：Q 低于最小稳定风量时风机进入不稳定区，
 *      压力不升反降，模型给出 bStall 让上层联锁有依据；
 *   ③ 风机曲线用二次式拟合仅在中段可信，故输出 bExtrapolated 提示 Q 已越过
 *      额定风量的 110%，此时结果只作趋势参考。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 1236 工业通风机性能试验、
 *                         《通风机与管网系统匹配》风机—管网交点法；风机相似定律见
 *                         GB/T 1236 附录 B（Q∝n、P∝n²、轴功率∝n³）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : 风量 m³/h，压力 Pa；调用周期 ≥100 ms
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rP0Pa      : REAL ｜ 风机零流量压头（Pa）>0
// [IN ] rKfan      : REAL ｜ 风机曲线系数（Pa/(m³/s)²）>0
// [IN ] rRduct     : REAL ｜ 管网阻力系数（Pa/(m³/s)²）>0，风阀开度越小越大
// [IN ] rQNomM3h   : REAL ｜ 额定风量（m³/h），用于外推判据
// [IN ] rQStallM3h : REAL ｜ 最小稳定风量（m³/h）
// [IN ] rEff       : REAL ｜ 风机效率 0.2..0.9
// [OUT] rQM3h      : REAL ｜ 实际风量（m³/h）
// [OUT] rPPa       : REAL ｜ 工况点压力（Pa）
// [OUT] rShaftKw   : REAL ｜ 轴功率（kW）
// [OUT] bStall     : BOOL ｜ 进入失速区（Q < 最小稳定风量）
// [OUT] bExtrapolated : BOOL ｜ 越过额定风量 110%，结果仅趋势参考
// [OUT] bBad       : BOOL ｜ 系数非法
// 计算口径 / formula: Q* = √(P0/(k+R))；P* = R·Q*²；轴功率 = P*·Q*/η
// 调用示例 / usage:
//   fbFan(rP0Pa := 2200.0, rKfan := 8000.0, rRduct := 12000.0, rQNomM3h := 20000.0,
//         rQStallM3h := 4000.0, rEff := 0.72);
//   rQ := fbFan.rQM3h; bStall := fbFan.bStall;
// 扫描周期 / scan:  100 ms~1 s；本件为代数解，无积分，调用越快响应越平滑
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；需 SQRT
//=============================================================================*)
FUNCTION_BLOCK FB_DL_SimFanDuctNetwork
VAR_INPUT
    rP0Pa      : REAL;    // 零流量压头 / Shutoff pressure
    rKfan      : REAL;    // 风机系数 / Fan coefficient
    rRduct     : REAL;    // 管网阻力 / Duct resistance
    rQNomM3h   : REAL;    // 额定风量 / Nominal flow
    rQStallM3h : REAL;    // 失速风量 / Stall flow
    rEff       : REAL;    // 效率 / Efficiency
END_VAR
VAR_OUTPUT
    rQM3h      : REAL;    // 风量 / Air flow
    rPPa       : REAL;    // 压力 / Pressure
    rShaftKw   : REAL;    // 轴功率 / Shaft power
    bStall     : BOOL;    // 失速 / Stall
    bExtrapolated : BOOL; // 外推 / Extrapolated
    bBad       : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    rQs        : REAL;    // 风量 m³/s / Flow in m3/s
    rPs        : REAL;    // 压力 Pa / Pressure
END_VAR
VAR CONSTANT
    DL_SEC_H   : REAL := 3600.0;   // 秒/小时 / Seconds per hour
    DL_KW      : REAL := 1000.0;   // W→kW
    DL_EXTRAP  : REAL := 1.1;      // 外推阈值 / Extrapolation ratio
END_VAR

bBad := FALSE;
bStall := FALSE;
bExtrapolated := FALSE;

// 段 1｜系数校验：任一项非正，交点无解或落在负风量区
IF (rP0Pa <= 0.0) OR (rKfan <= 0.0) OR (rRduct <= 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rEff < 0.2) OR (rEff > 0.9) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜交点：P0 − k·Q² = R·Q² ⇒ Q = √(P0/(k+R))
rQs := SQRT(rP0Pa / (rKfan + rRduct));
rPs := rRduct * rQs * rQs;

// 段 3｜换算与功率
rQM3h := rQs * DL_SEC_H;
rPPa := rPs;
rShaftKw := rPs * rQs / rEff / DL_KW;

// 段 4｜失速与外推判据
bStall := (rQM3h < rQStallM3h);
IF rQNomM3h > 0.0 THEN
    bExtrapolated := (rQM3h > rQNomM3h * DL_EXTRAP);
END_IF;
END_FUNCTION_BLOCK
