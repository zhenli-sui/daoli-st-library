(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimAnalogSensor
 * 类型 (Type)           : FB（4~20mA 模拟量传感器仿真模型：量程 + 噪声 + 漂移 + 故障）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 按真实工程量反推 4~20mA 环路电流，并叠加现场必然存在的
 *                         三类误差：随机噪声、零点慢漂移、以及可注入的四类故障
 *                         （断线/超程/漂移加速/冻结）。用于在没有真实传感器时
 *                         调试采集链、量程换算、滤波参数与断线诊断。
 *                         现场价值：采集链的断线判据（电流 <3.6mA）与超程判据
 *                         （>20.5mA）只能靠仿真验证，真机上没人敢去拔线。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60381-1（模拟量信号
 *                         4~20mA 直流电流环）与 IEC 60770（变送器性能评定：
 *                         量程、零点漂移、重复性）的术语与量级独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         噪声用 xorshift 伪随机（无平台相关 rand）。
 * 接口约定 (Contract)   : 仿真器输出的是"环路上量到的电流"与"上层换算出的 PV"，
 *                         两者都带误差；真实值 rTruePhys 由测试激励给定。调用
 *                         周期必须恒定，rDtS 与调用周期一致，否则漂移量算错。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTruePhys  : REAL ｜ 真实工程量（由测试激励给出）
// [IN   ] rRangeLo   : REAL ｜ 量程下限（对应 4mA）
// [IN   ] rRangeHi   : REAL ｜ 量程上限（对应 20mA）
// [IN   ] rNoiseAmp  : REAL ｜ 噪声幅值（工程量单位，峰峰值的 1/2）
// [IN   ] rDriftPerH : REAL ｜ 零点漂移速率（工程量/小时，可负）
// [IN   ] nFault      : INT ｜ 0=正常 1=断线 2=超程 3=漂移加速 4=冻结
// [IN   ] rDtS       : REAL ｜ 调用周期（s），须与实际调用周期一致
// [IN   ] bEnable    : BOOL｜ FALSE 时复位内部状态（重新上电）
// [OUT  ] rRawMa     : REAL ｜ 环路电流（mA）
// [OUT  ] rPv        : REAL ｜ 上层按 4~20mA 线性换算得到的工程量
// [OUT  ] bWireBreak : BOOL ｜ 断线（电流 <3.6mA）
// [OUT  ] bOverRange : BOOL ｜ 超程（电流 >20.5mA）
// 调用示例 / usage: fbSim(rTruePhys := 45.0, rRangeLo := 0.0, rRangeHi := 100.0,
//   rNoiseAmp := 0.05, rDriftPerH := 0.2, nFault := 0, rDtS := 0.1,
//   bEnable := TRUE, rRawMa => rMa, rPv => rPv, bWireBreak => bWb);
// 扫描周期 / scan:   状态保持型；建议 100ms 调用（与采集任务同周期），漂移按 rDtS
//                     积分，周期抖动会直接体现在漂移量上
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimAnalogSensor
VAR_INPUT
    rTruePhys  : REAL;
    rRangeLo   : REAL;
    rRangeHi   : REAL;
    rNoiseAmp  : REAL;
    rDriftPerH : REAL;
    nFault     : INT;
    rDtS       : REAL;
    bEnable    : BOOL;
END_VAR
VAR_OUTPUT
    rRawMa     : REAL;
    rPv        : REAL;
    bWireBreak : BOOL;
    bOverRange : BOOL;
END_VAR
VAR
    rSpan   : REAL;
    rDrift  : REAL;
    rEff    : REAL;
    rNorm   : REAL;
    rNoise  : REAL;
    rHold   : REAL;
    dwSeed  : DWORD := 16#0000C0DE;
    nRaw    : INT;
    bInit   : BOOL;
END_VAR

IF NOT bEnable THEN
    rDrift := 0.0;
    rHold := 4.0;
    dwSeed := 16#0000C0DE;
    rRawMa := 4.0;
    rPv := rRangeLo;
    bWireBreak := FALSE;
    bOverRange := FALSE;
    bInit := FALSE;
ELSE
    IF NOT bInit THEN
        bInit := TRUE;
        rDrift := 0.0;
    END_IF

    rSpan := rRangeHi - rRangeLo;
    IF rSpan <= 0.0 THEN
        (* 量程配错：按非法量程输出端点，避免除零 *)
        rNorm := 0.0;
    ELSE
        rNorm := (rTruePhys - rRangeLo) / rSpan;
    END_IF

    (* 1) 漂移积分：故障 3 把漂移速率放大 10 倍，模拟密封失效 *)
    IF nFault = 3 THEN
        rDrift := rDrift + rDriftPerH * 10.0 * rDtS / 3600.0;
    ELSE
        rDrift := rDrift + rDriftPerH * rDtS / 3600.0;
    END_IF

    (* 2) 伪随机噪声（xorshift32，确定性可复现） *)
    dwSeed := dwSeed XOR SHL(dwSeed, 13);
    dwSeed := dwSeed XOR SHR(dwSeed, 17);
    dwSeed := dwSeed XOR SHL(dwSeed, 5);
    nRaw := DWORD_TO_INT(SHR(dwSeed, 16));
    rNoise := (INT_TO_REAL(nRaw) - 32768.0) / 32768.0 * rNoiseAmp;

    rEff := rTruePhys + rDrift + rNoise;

    (* 3) 工程量 → 环路电流（4mA 起点，16mA 跨度） *)
    rRawMa := 4.0 + rNorm * 16.0;
    IF rSpan > 0.0 THEN
        rRawMa := 4.0 + (rEff - rRangeLo) / rSpan * 16.0;
    END_IF

    (* 4) 故障注入：断线拉到底、超程顶到 22mA、冻结保持冻结瞬间的电流 *)
    IF nFault = 1 THEN
        rRawMa := 0.0;
    ELSIF nFault = 2 THEN
        rRawMa := 22.0;
    ELSIF nFault = 4 THEN
        rRawMa := rHold;
    END_IF

    IF nFault <> 4 THEN
        rHold := rRawMa;      // 正常时持续刷新"保持值"，冻结才有意义
    END_IF

    bWireBreak := (rRawMa < 3.6);
    bOverRange := (rRawMa > 20.5);

    (* 5) 上层按 4~20mA 反算工程量（含误差，正是要观察的对象） *)
    rPv := rRangeLo + (rRawMa - 4.0) / 16.0 * rSpan;
    IF rSpan <= 0.0 THEN
        rPv := rRangeLo;
    END_IF
END_IF
END_FUNCTION_BLOCK
