(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SignalNoiseInject
 * 类型 (Type)           : FC（仿真：确定性信号噪声与尖峰注入）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·信号激励
 * 功能 (Function)       : 给模拟量叠加"均匀噪声 + 周期性尖峰"。噪声用 xorshift32
 *                         伪随机（同一种子必得同一序列），保证回归可复现；尖峰按
 *                         每 N 个样本注入一次，幅度为噪声幅值的 nSpikeTimes 倍，
 *                         用来触发滤波器的限幅与坏值剔除分支。二者叠加后才像真实
 *                         现场的 4-20mA 回路：底噪持续存在，偶发尖峰由变频器干扰
 *                         或接触不良造成。本件无状态，种子由调用方按通道给不同值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Marsaglia xorshift32 伪随机
 *                         算法（J. Marsaglia 2003 论文公开算法）与工频干扰/接触
 *                         尖峰的现场特征独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : nSeed 为 IN_OUT，调用方须保持跨周期不变才能得到连续序列；
 *                         同种子同调用次数 → 同输出（可复现）。输出不做量程钳位，
 *                         钳位属于下游滤波/限幅件的职责。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rClean       : REAL ｜ 无噪真值
// [IN   ] rAmp         : REAL ｜ 均匀噪声半幅（±）
// [IN   ] nSpikeEvery  : INT  ｜ 每第 N 个样本注入尖峰（0 不注入）
// [IN   ] rSpikeTimes  : REAL ｜ 尖峰倍数（相对 rAmp）
// [IN   ] bSpikeSigned : BOOL ｜ TRUE=尖峰有正负，FALSE=只正向（接触抖动常见单向）
// [IN_OUT] nSeed       : DWORD｜ xorshift32 状态，调用方持有；为 0 时内部取初值
// [IN   ] nIndex       : DINT ｜ 样本序号（调用方递增），用于尖峰节拍
// [OUT  ] rOut         : REAL ｜ 注入后信号
// [OUT  ] bSpike       : BOOL ｜ 本样本含尖峰
// [OUT  ] rNoise       : REAL ｜ 本次噪声分量（含尖峰），便于单独统计
// 调用示例 / usage:
//   rNoisy := FC_DL_SignalNoiseInject(rClean := rPv, rAmp := 0.02,
//       nSpikeEvery := 500, rSpikeTimes := 8.0, bSpikeSigned := FALSE,
//       nSeed := dwSeed, nIndex := diSample, rOut => rOut, bSpike => bSp,
//       rNoise => rNz);
// 扫描周期 / scan:   每样本调用一次；纯函数，仅改 IN_OUT 种子，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；DWORD 异或与移位，跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_SignalNoiseInject : REAL
VAR_INPUT
    rClean       : REAL;
    rAmp         : REAL := 0.01;
    nSpikeEvery  : INT := 0;
    rSpikeTimes  : REAL := 8.0;
    bSpikeSigned : BOOL := FALSE;
    nIndex       : DINT;
END_VAR
VAR_IN_OUT
    nSeed : DWORD;
END_VAR
VAR_OUTPUT
    rOut   : REAL;
    bSpike : BOOL;
    rNoise : REAL;
END_VAR
VAR
    dwX    : DWORD;
    rU     : REAL;
    rN     : REAL;
    rSp    : REAL;
    rAmpA  : REAL;
END_VAR

FC_DL_SignalNoiseInject := rClean;
rOut := rClean;
bSpike := FALSE;
rNoise := 0.0;

rAmpA := ABS(rAmp);
IF rAmpA <= 0.0 THEN
    RETURN;
END_IF

// xorshift32：种子为 0 时给出非零初值，否则序列恒为 0
dwX := nSeed;
IF dwX = DWORD#0 THEN
    dwX := DWORD#16#2545F491;
END_IF
dwX := dwX XOR SHL(dwX, 13);
dwX := dwX XOR SHR(dwX, 17);
dwX := dwX XOR SHL(dwX, 5);
nSeed := dwX;

// 取低 16 位按无符号映射到 [-1, 1]：用 DWORD_TO_INT 会走有符号，高半区落到 [-2,-1)
rU := UDINT_TO_REAL(DWORD_TO_UDINT(dwX AND DWORD#16#FFFF)) / 65535.0 * 2.0 - 1.0;
rN := rU * rAmpA;

// 周期性尖峰：单向尖峰模拟接触抖动，双向模拟工频冲击
IF (nSpikeEvery > 0) AND ((nIndex MOD INT_TO_DINT(nSpikeEvery)) = 0) THEN
    bSpike := TRUE;
    rSp := rAmpA * ABS(rSpikeTimes);
    IF bSpikeSigned AND (rU < 0.0) THEN
        rSp := -rSp;
    END_IF
    rN := rN + rSp;
END_IF

rNoise := rN;
rOut := rClean + rN;
FC_DL_SignalNoiseInject := rOut;

END_FUNCTION
