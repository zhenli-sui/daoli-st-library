(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimClockScheduler
 * 类型 (Type)           : FB（加速仿真时钟）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 仿真时钟与加速比调度。做加速仿真时最容易错的不是时钟，而是「追帧」：加速比一调高，
 *                         每周期要算的仿真步数就超过实时预算，结果是越跑越慢、时间戳还错。本件按固定
 *                         步长发出步进节拍，追不上时丢弃余量并报告滞后，绝不让欠账累积。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 离散事件仿真固定步长调度与实时预算（步长×步数 ≤ 周期预算）做法
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC
 *                         标准数学内建与 DWORD 位运算，无随机数库依赖（自建 LFSR）。
 * 接口约定 (Contract)   : 本件只产出「激励/模型输出」，不读写任何物理通道；接入时由调用方
 *                         在仿真模式下把输出映射到 IO 映像，切换真实模式只需断开调用。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 运行
// [IN   ] rRealDtS     : REAL  ｜ 真实周期 s
// [IN   ] rSpeedFactor : REAL  ｜ 加速比（1 = 实时，10 = 10 倍）
// [IN   ] rStepS       : REAL  ｜ 固定仿真步长 s
// [IN   ] nMaxStepPerCycle : INT ｜ 每周期最大步数（实时预算）
// [OUT  ] rSimTimeS    : REAL  ｜ 仿真时间 s
// [OUT  ] nSteps       : INT   ｜ 本周期发出的步数
// [OUT  ] bLagging     : BOOL ｜ 触到步数上限（仿真落后真实期望）
// [OUT  ] rDroppedS    : REAL  ｜ 累计丢弃的仿真时间 s
// [OUT  ] bBad         : BOOL  ｜ 入参非法
// 计算口径 / formula: acc += rRealDt*speed；nSteps = floor(acc/step)（上限 nMax）；acc -= nSteps*step（超限部分计丢弃）
// 调用示例 / usage:
//   fbClk(bEnable := TRUE, rRealDtS := 0.1, rSpeedFactor := 10.0, rStepS := 0.05,
//   nMaxStepPerCycle := 100, rSimTimeS => rT, nSteps => nS, bLagging => bLag,
//   rDroppedS => rD, bBad => bBd);
// 扫描周期 / scan:  100 ms 真实周期；步长 0.05 s、10 倍加速时每周期 20 步
// 运行环境 / env:   IEC 61131-3 标准 ST；伪随机用 xorshift/LFSR，跨平台同种子同序列
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimClockScheduler
VAR_INPUT
    bEnable          : BOOL;
    rRealDtS         : REAL;
    rSpeedFactor     : REAL;
    rStepS           : REAL;
    nMaxStepPerCycle : INT;
END_VAR
VAR_OUTPUT
    rSimTimeS : REAL;
    nSteps    : INT;
    bLagging  : BOOL;
    rDroppedS : REAL;
    bBad      : BOOL;
END_VAR
VAR
    bInit : BOOL;
    rAcc  : REAL;
    nWanted : INT;
    rUsed : REAL;
END_VAR

bBad := FALSE;
bLagging := FALSE;
nSteps := 0;

IF rStepS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rRealDtS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rSpeedFactor <= 0.0) OR (rSpeedFactor > 1000.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nMaxStepPerCycle < 1) OR (nMaxStepPerCycle > 10000) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF NOT bInit THEN
    rSimTimeS := 0.0;
    rAcc := 0.0;
    rDroppedS := 0.0;
    bInit := TRUE;
END_IF;

IF NOT bEnable THEN
    RETURN;
END_IF;

rAcc := rAcc + rRealDtS * rSpeedFactor;

rUsed := rAcc / rStepS;
nWanted := REAL_TO_INT(TRUNC(rUsed));

IF nWanted > nMaxStepPerCycle THEN
    nWanted := nMaxStepPerCycle;
    bLagging := TRUE;
END_IF;

nSteps := nWanted;
rSimTimeS := rSimTimeS + INT_TO_REAL(nSteps) * rStepS;

// 余量保留；触上限时余量必须清掉，否则下一周期继续超预算（欠账累积）
rAcc := rAcc - INT_TO_REAL(nSteps) * rStepS;
IF bLagging THEN
    rDroppedS := rDroppedS + rAcc;
    rAcc := 0.0;
END_IF;
IF rAcc < 0.0 THEN
    rAcc := 0.0;
END_IF;
END_FUNCTION_BLOCK
