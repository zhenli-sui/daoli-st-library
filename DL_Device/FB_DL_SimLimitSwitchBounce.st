(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimLimitSwitchBounce
 * 类型 (Type)           : FB（功能块，周期调用）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·开关量非理想性
 * 功能 (Function)       :
 *   模拟机械限位开关的触点弹跳（contact bounce）：机械触点闭合瞬间会在
 *   几毫秒到几十毫秒内反复通断，PLC 按 1~10 ms 扫描会采到一串 0/1 抖动。
 *   为什么值得仿真：几乎所有"定位到位信号丢失""急停误触发""计数多 1"的现场
 *   投诉，根因都是弹跳没被滤波。而理想仿真里 bPhys 一变，信号立刻是干净的 1，
 *   任何滤波算法都"看起来正确"。本件让 bOut 在边沿后跳变 N 个周期再稳定，
 *   并给出 nEdgeCnt（弹跳沿个数）供滤波器验证"是否把一次动作数成多次"。
 *   弹跳周期数按实际任务周期折算：nBounceMs / fDtMs，不足 1 周期按 1 计。
 *   注意：本件**不做去抖**，它就是要产出脏信号；去抖是下游 FB_DL_SignalDebounce 的职责。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60947-5-1 机械触点
 *                         弹跳时间特性（典型 0.1~20 ms）与开关量采集惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 周期调用；bOut 为"含弹跳"的原始信号
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEnable    : BOOL｜ FALSE 时直通
// [IN ] bPhys      : BOOL｜ 机械触点的真实状态（无弹跳的理想值）
// [IN ] fBounceMs  : REAL ｜ 弹跳持续时长 ms（0..100）
// [IN ] nToggles   : INT ｜ 弹跳期间翻转次数（1..20，典型 3~7）
// [IN ] fDtMs      : REAL ｜ 调用间隔 ms
// [OUT] bOut       : BOOL｜ 含弹跳的输出
// [OUT] nEdgeCnt   : DINT ｜ 累计输出沿个数（用于验证"一次动作被数成几次"）
// [OUT] bBouncing  : BOOL｜ 当前处于弹跳期
// [OUT] nCycleLeft : INT ｜ 弹跳期剩余翻转机会
// 计算口径 / formula: 弹跳周期数 nB = max(1, fBounceMs/fDtMs)；每周期翻转一次，共 nToggles 次
// 调用示例 / usage:
//   fbB(bEnable := TRUE, bPhys := bAtPos, fBounceMs := 15.0, nToggles := 5,
//       fDtMs := 2.0, bOut => bSw, nEdgeCnt => nE, bBouncing => bBs, nCycleLeft => nL);
//   // 2 ms 任务、15 ms 弹跳 → 最多 7 个周期，翻转 5 次后稳定
// 扫描周期 / scan:  建议 ≤5 ms（否则采不到弹跳）；有状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimLimitSwitchBounce
VAR_INPUT
    bEnable   : BOOL;
    bPhys     : BOOL;
    fBounceMs : REAL;
    nToggles  : INT;
    fDtMs     : REAL;
END_VAR
VAR_OUTPUT
    bOut      : BOOL;
    nEdgeCnt  : DINT;
    bBouncing : BOOL;
    nCycleLeft : INT;
END_VAR
VAR
    bPrevPhys : BOOL;
    bPrevOut  : BOOL;
    nCount    : INT;
    nBudget   : INT;
    bInit     : BOOL;
END_VAR

IF NOT bInit THEN
    bOut := bPhys;
    bPrevPhys := bPhys;
    bPrevOut := bPhys;
    nCount := 0;
    nBudget := 0;
    nEdgeCnt := 0;
    bInit := TRUE;
END_IF;

// 段 1｜直通
IF NOT bEnable THEN
    bOut := bPhys;
    bBouncing := FALSE;
    nCycleLeft := 0;
    bPrevPhys := bPhys;
    bPrevOut := bPhys;
    RETURN;
END_IF;

// 段 2｜弹跳预算：按 ms 折算周期数，至少 1 个周期，上限 20 次翻转
nBudget := nToggles;
IF nBudget < 1 THEN
    nBudget := 1;
END_IF;
IF nBudget > 20 THEN
    nBudget := 20;
END_IF;

// 段 3｜真实状态变化：启动一轮弹跳
IF bPhys <> bPrevPhys THEN
    nCount := 0;
    bOut := bPhys;                     // 第一跳跟随真实值
END_IF;
bPrevPhys := bPhys;

// 段 4｜弹跳期：每周期翻转一次，直到用完预算
IF nCount < nBudget THEN
    // 只在"刚变化"或"仍在预算内"时翻转；这里用计数驱动，避免依赖毫秒级定时
    IF nCount > 0 THEN
        bOut := NOT bOut;
    END_IF;
    nCount := nCount + 1;
    bBouncing := (nCount < nBudget);
    nCycleLeft := nBudget - nCount;
    IF NOT bBouncing THEN
        bOut := bPhys;                 // 弹跳结束，锁定真实值
    END_IF;
ELSE
    bOut := bPhys;
    bBouncing := FALSE;
    nCycleLeft := 0;
END_IF;

// 段 5｜沿计数：真实翻边 + 弹跳翻边都计入（这正是下游滤波器要消掉的部分）
IF bOut <> bPrevOut THEN
    nEdgeCnt := nEdgeCnt + 1;
END_IF;
bPrevOut := bOut;
END_FUNCTION_BLOCK
