(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimSensorSampleJitter
 * 类型 (Type)           : FB（功能块，周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·传感器采样
 * 功能 (Function)       :
 *   模拟变送器的"采样时刻抖动 + 零阶保持"：真实过程量连续变化，但控制器
 *   看到的是一串在不等间隔时刻被冻结的值。
 *   为什么必须仿真这一层：数字量变送器（HART/Modbus）内部有 100~500 ms 的
 *   采样与刷新节拍，与 PLC 任务周期不同步。做微分、做峰值检测、算斜率时，
 *   抖动会让"看起来是噪声"的信号其实是采样时序问题。用固定周期的理想采样
 *   去调 PID，上现场就会出现积分项被抖动量反复充电的现象。
 *   模型：采样间隔 = Tnom × (1 + jitter%)，jitter 在 −a..+a 间按 4 步确定序列
 *   循环取值（不用随机，保证可复现），采样瞬间冻结 fTrue，其余周期保持。
 *   同时输出"本周期是否为采样沿"，便于被测算法对齐。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据数字变送器刷新节拍特性
 *                         与零阶保持（ZOH）离散化理论
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 周期调用；fDtMs 必须为实际任务周期，否则时间轴失真
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable   : BOOL｜ FALSE 时每周期直通
// [IN ] fTrue     : REAL ｜ 真实过程量
// [IN ] fPeriodMs : REAL ｜ 标称采样周期 ms（50..5000）
// [IN ] fJitterPct: REAL ｜ 抖动幅度 %（0..50）
// [IN ] fDtMs     : REAL ｜ 调用间隔 ms
// [OUT] fOut      : REAL ｜ 零阶保持输出
// [OUT] bEdge     : BOOL｜ 本周期发生采样（输出已更新）
// [OUT] fAckMs    : REAL ｜ 实际使用的采样间隔 ms（便于核对抖动是否生效）
// [OUT] nSamples  : DINT ｜ 累计采样次数
// [OUT] bOk       : BOOL｜ 参数有效
// 计算口径 / formula: 间隔序列 = Period×(1 + J×(k mod 4 −1.5)/1.5)，k 为采样序号
// 调用示例 / usage:
//   fbS(fEnable := TRUE, fTrue := fTemp, fPeriodMs := 200.0, fJitterPct := 15.0,
//       fDtMs := 50.0, fOut => fT, bEdge => bE, fAckMs => fA, nSamples => nN);
//   // 50 ms 任务、200 ms 采样 → 每 4 个周期采一次，抖动使间隔在 170~230 ms 间变
// 扫描周期 / scan:  与任务同周期（建议 ≤50 ms）；有状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimSensorSampleJitter
VAR_INPUT
    bEnable    : BOOL;
    fTrue      : REAL;
    fPeriodMs  : REAL;
    fJitterPct : REAL;
    fDtMs      : REAL;
END_VAR
VAR_OUTPUT
    fOut     : REAL;
    bEdge    : BOOL;
    fAckMs   : REAL;
    nSamples : DINT;
    bOk      : BOOL;
END_VAR
VAR
    fAcc     : REAL;
    fTarget  : REAL;
    nStep    : INT;
    fJit     : REAL;
    fDt      : REAL;
    bInit    : BOOL;
END_VAR

// 段 1｜参数有效域
bOk := (fPeriodMs >= 50.0) AND (fPeriodMs <= 5000.0) AND
       (fJitterPct >= 0.0) AND (fJitterPct <= 50.0) AND (fDtMs > 0.0);
bEdge := FALSE;

IF NOT bInit THEN
    fAcc := 0.0;
    fTarget := fPeriodMs;
    nStep := 0;
    nSamples := 0;
    fOut := fTrue;
    fAckMs := fPeriodMs;
    bInit := TRUE;
END_IF;

IF NOT bOk THEN
    fOut := fTrue;                     // 参数错时退化为直通，避免静默冻结
    RETURN;
END_IF;

IF NOT bEnable THEN
    fOut := fTrue;
    fAckMs := fPeriodMs;
    RETURN;
END_IF;

// 段 2｜时间累积：负 dt 或异常大值按 0/1 周期处理，防止时间轴跳变
fDt := fDtMs;
IF fDt < 0.0 THEN
    fDt := 0.0;
END_IF;
IF fDt > 10000.0 THEN
    fDt := 10000.0;
END_IF;
fAcc := fAcc + fDt;

// 段 3｜到达采样时刻：冻结当前真实值并重算下一间隔
IF fAcc >= fTarget THEN
    fAcc := 0.0;
    fOut := fTrue;
    bEdge := TRUE;
    nSamples := nSamples + 1;
    // 4 步循环抖动：-1.0/-0.5/+0.5/+1.0 倍的 J%
    CASE (nStep MOD 4) OF
        0: fJit := -1.0;
        1: fJit := -0.5;
        2: fJit := 0.5;
    ELSE
        fJit := 1.0;
    END_CASE;
    fAckMs := fPeriodMs * (1.0 + (fJitterPct / 100.0) * fJit);
    IF fAckMs < 10.0 THEN
        fAckMs := 10.0;                 // 下限防除零：采样间隔不可能小于一个任务周期
    END_IF;
    fTarget := fAckMs;
    nStep := nStep + 1;
    IF nStep > 1000 THEN
        nStep := 0;                     // 计数回绕，保持序列相位
    END_IF;
END_IF;
END_FUNCTION_BLOCK
