(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimHeater
 * 类型 (Type)           : FB（加热器一阶热模型：功率限幅 + 散热 + 超温）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 用一阶集总热容模型模拟电加热器：dT/dt =（输入功率 −
 *                         散热）/ 热容。可调加热功率、环境温度、散热系数与热容，
 *                         输出温度与超温标志。
 *                         现场价值：调温 PID 的积分时间与加热功率、热容直接相关；
 *                         在办公室用这个模型把参数整到"不超调、能到温"，再上
 *                         真机就只需微调，避免真机上反复烧超温。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据一阶集总热容方程（GB/T 10067
 *                         电热装置通用技术要求中的热平衡关系）独立实现；
 *                         未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 热容单位 kJ/K；功率 kW；散热系数 W/K（按温差线性散热）。
 *                         模型不含相变与辐射非线性，仅适用于 0~300℃ 的电阻加热
 *                         场景；bOverTemp 为纯标志，不做切断（切断属安全逻辑）。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rPowerCmdKw : REAL ｜ 加热功率指令（kW）
// [IN   ] rRatedKw    : REAL ｜ 加热器额定功率（kW，用于限幅）
// [IN   ] rAmbientC   : REAL ｜ 环境温度（℃）
// [IN   ] rThermalKjK : REAL ｜ 热容（kJ/K，水 4.18kJ/kg·K × 质量）
// [IN   ] rLossWK     : REAL ｜ 散热系数（W/K）
// [IN   ] rOverTempC  : REAL ｜ 超温阈值（℃）
// [IN   ] rDtS        : REAL ｜ 调用周期（s）
// [IN   ] bReset      : BOOL｜ 复位温度到环境温度
// [OUT  ] rTempC      : REAL ｜ 当前温度（℃）
// [OUT  ] rPowerPct   : REAL ｜ 实际输出功率占额定（%）
// [OUT  ] bOverTemp   : BOOL ｜ 超温
// [OUT  ] bValid      : BOOL ｜ 入参合法（热容与周期 >0）
// 调用示例 / usage: fbHt(rPowerCmdKw := 6.0, rRatedKw := 9.0, rAmbientC := 20.0,
//   rThermalKjK := 42.0, rLossWK := 15.0, rOverTempC := 95.0, rDtS := 0.2,
//   bReset := FALSE, rTempC => rT, rPowerPct => rP, bOverTemp => bOv,
//   bValid => bOk);
// 扫描周期 / scan:   状态保持型；建议 100~200ms（热过程时间常数通常分钟级，
//                     周期过大只影响积分精度，不影响稳定性）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimHeater
VAR_INPUT
    rPowerCmdKw : REAL;
    rRatedKw    : REAL;
    rAmbientC   : REAL;
    rThermalKjK : REAL;
    rLossWK     : REAL;
    rOverTempC  : REAL;
    rDtS        : REAL;
    bReset      : BOOL;
END_VAR
VAR_OUTPUT
    rTempC    : REAL;
    rPowerPct : REAL;
    bOverTemp : BOOL;
    bValid    : BOOL;
END_VAR
VAR
    rPwr   : REAL;
    rNetW  : REAL;
    rDT    : REAL;
END_VAR

rPowerPct := 0.0;
bOverTemp := FALSE;
bValid := FALSE;

IF bReset THEN
    rTempC := rAmbientC;
END_IF

IF (rThermalKjK > 0.0) AND (rDtS > 0.0) AND (rRatedKw > 0.0) THEN
    bValid := TRUE;

    (* 1) 功率限幅（含负值钳位：加热器不能制冷） *)
    rPwr := rPowerCmdKw;
    IF rPwr > rRatedKw THEN
        rPwr := rRatedKw;
    END_IF
    IF rPwr < 0.0 THEN
        rPwr := 0.0;
    END_IF
    rPowerPct := rPwr / rRatedKw * 100.0;

    (* 2) 净热功率（W）：输入 − 温差散热 *)
    rNetW := rPwr * 1000.0 - rLossWK * (rTempC - rAmbientC);

    (* 3) 温升：dT = Q / C，Q 用 W·s = J，C 用 kJ/K 需 ×1000 *)
    rDT := rNetW * rDtS / (rThermalKjK * 1000.0);
    rTempC := rTempC + rDT;

    (* 4) 无加热且低于环境时不再下降（自然对流下限） *)
    IF (rPwr <= 0.0) AND (rTempC < rAmbientC) THEN
        rTempC := rAmbientC;
    END_IF

    bOverTemp := (rTempC >= rOverTempC);
ELSE
    bValid := FALSE;
END_IF
END_FUNCTION_BLOCK
