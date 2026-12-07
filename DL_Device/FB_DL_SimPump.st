(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimPump
 * 类型 (Type)           : FB（离心泵仿真：扬程-流量曲线 + 汽蚀 + 干转）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 按相似定律（Q∝n、H∝n²）把额定曲线缩放到当前转速，
 *                         再叠加快门/管路的二次阻力，解出工作点流量与扬程；
 *                         同时给出轴功率、汽蚀余量不足与干转标志。
 *                         现场价值：泵的"流量上不去"通常不是泵坏，而是阀门开度
 *                         与管路阻力把工作点推离高效区；仿真能在改管之前先算
 *                         清楚，也能验证低液位时的防干转判据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 3216（回转动力泵
 *                         性能试验）与 ISO 9906（泵性能验收等级）的相似定律与
 *                         汽蚀余量术语独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 曲线为三点近似（关死点/额定点/最大点），只保证单调
 *                         下降段；汽蚀判据用"吸入压 − 饱和压 − 流速头"与必需
 *                         汽蚀余量比较，不建模气体析出动力学。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSpeedRpm   : REAL ｜ 当前转速（rpm）
// [IN   ] rRatedRpm   : REAL ｜ 额定转速（rpm）
// [IN   ] rQmaxM3h    : REAL ｜ 额定转速下的最大流量（m³/h，关死点扬程对应 0）
// [IN   ] rHeadMaxM   : REAL ｜ 关死点扬程（m）
// [IN   ] rValvePct   : REAL ｜ 出口阀开度（%，100=全开）
// [IN   ] rSuctionKpa : REAL ｜ 吸入侧压力（kPa 绝压）
// [IN   ] rNpshReqM   : REAL ｜ 必需汽蚀余量（m）
// [IN   ] bDryRun     : BOOL｜ 注入干转（无液）
// [OUT  ] rFlowM3h    : REAL ｜ 工作点流量（m³/h）
// [OUT  ] rHeadM      : REAL ｜ 工作点扬程（m）
// [OUT  ] rPowerKw    : REAL ｜ 轴功率估算（kW）
// [OUT  ] bCavitation : BOOL ｜ 汽蚀（NPSHa < NPSHr）
// [OUT  ] bDryAlarm   : BOOL ｜ 干转告警
// [OUT  ] bValid      : BOOL ｜ 入参合法
// 调用示例 / usage: fbPmp(rSpeedRpm := 1450.0, rRatedRpm := 1450.0,
//   rQmaxM3h := 50.0, rHeadMaxM := 32.0, rValvePct := 80.0,
//   rSuctionKpa := 95.0, rNpshReqM := 3.0, bDryRun := FALSE,
//   rFlowM3h => rQ, rHeadM => rH, rPowerKw => rPw,
//   bCavitation => bCav, bDryAlarm => bDry, bValid => bOk);
// 扫描周期 / scan:   状态保持型但无积分；建议 200~500ms（工艺量慢变）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimPump
VAR_INPUT
    rSpeedRpm   : REAL;
    rRatedRpm   : REAL;
    rQmaxM3h    : REAL;
    rHeadMaxM   : REAL;
    rValvePct   : REAL;
    rSuctionKpa : REAL;
    rNpshReqM   : REAL;
    bDryRun     : BOOL;
END_VAR
VAR_OUTPUT
    rFlowM3h    : REAL;
    rHeadM      : REAL;
    rPowerKw    : REAL;
    bCavitation : BOOL;
    bDryAlarm   : BOOL;
    bValid      : BOOL;
END_VAR
VAR
    rRat    : REAL;
    rH0     : REAL;
    rQ0     : REAL;
    rKpipe  : REAL;
    rNpsha  : REAL;
    rQ2     : REAL;
    rFlow   : REAL;
    rHead   : REAL;
END_VAR

rFlowM3h := 0.0;
rHeadM := 0.0;
rPowerKw := 0.0;
bCavitation := FALSE;
bValid := FALSE;

IF (rRatedRpm > 0.0) AND (rQmaxM3h > 0.0) AND (rHeadMaxM > 0.0) AND (rSpeedRpm >= 0.0) THEN
    bValid := TRUE;
    rRat := rSpeedRpm / rRatedRpm;

    (* 1) 相似定律缩放：Q∝n，H∝n² *)
    rH0 := rHeadMaxM * rRat * rRat;
    rQ0 := rQmaxM3h * rRat;

    (* 2) 出口阀开度折算管路阻力：全关时阻力趋于无穷（用大系数近似） *)
    IF rValvePct <= 1.0 THEN
        rKpipe := 1.0E6;
    ELSE
        rKpipe := rH0 / (rQ0 * rQ0) * (100.0 / rValvePct) * (100.0 / rValvePct);
    END_IF

    (* 3) 解工作点：H = H0 - k·Q² 与 H = kpipe·Q² 相交 → Q² = H0/(k+kpipe) *)
    rQ2 := rH0 / (rH0 / (rQ0 * rQ0) + rKpipe);
    IF rQ2 < 0.0 THEN
        rQ2 := 0.0;
    END_IF
    rFlow := SQRT(rQ2);
    rHead := rKpipe * rQ2;

    (* 4) 干转：无液则流量与扬程为 0，功率按空载计 *)
    IF bDryRun THEN
        rFlow := 0.0;
        rHead := 0.0;
        bDryAlarm := TRUE;
        rPowerKw := rH0 * 0.02;      // 空载摩擦近似
    ELSE
        bDryAlarm := FALSE;
        (* 轴功率 P ≈ ρgQH/η，取 ρ=1000, η=0.65，Q 换算 m³/s *)
        rPowerKw := 1000.0 * 9.81 * (rFlow / 3600.0) * rHead / 0.65 / 1000.0;
    END_IF

    (* 5) 汽蚀：NPSHa = (p_s − p_v)/(ρg)，p_v 取 20℃ 水 2.34kPa *)
    rNpsha := (rSuctionKpa - 2.34) * 1000.0 / (1000.0 * 9.81);
    bCavitation := (rNpsha < rNpshReqM) AND (rFlow > 0.1);

    rFlowM3h := rFlow;
    rHeadM := rHead;
ELSE
    bValid := FALSE;
END_IF
END_FUNCTION_BLOCK
