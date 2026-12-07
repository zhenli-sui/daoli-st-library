(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DiagIntermittentLatch
 * 类型 (Type)           : FB（计数 + 窗口计时 + 锁存，跨周期保持）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（间歇故障去抖锁存）
 * 功能 (Function)       :
 *   间歇故障的「N 次确认」去抖锁存：一次闪断不出报警；窗口内累计够 N 次才置位，
 *   并且置位后即使信号消失也保持，直到人工确认。
 *   这个件解决的是现场最两难的一类信号——触点抖动、通讯瞬时丢包、传感器瞬断：
 *   直接报警会淹没操作员（一天几百次），完全不报又怕漏掉真故障。
 *   计数确认把「噪声」和「早期劣化」分开：同样一次闪断，它出现的频率就是判据。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 第 3 版边沿与计数器
 *                         语义、IEC 62682 报警系统性抖动（chattering）抑制要求、
 *                         NAMUR NE 43 信号有效性分级；确认计数与窗口机制自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用 TON 与计数器
 * 接口约定 (Contract)   : 只在 bEn 时计数；bAck 上升沿清计数与锁存；
 *                         窗口 tWindow 到期未达 N 次则计数清零重新累计（不跨窗口累计）；
 *                         锁存后不再计数，避免刷成饱和值
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEn     : BOOL ｜ 使能
// [IN ] bSignal : BOOL ｜ 被监视的间歇信号
// [IN ] nNeed   : INT ｜ 窗口内需要的上升沿次数（典型 3~5）
// [IN ] tWindow : TIME ｜ 统计窗口（典型 10~60 min）
// [IN ] bAck    : BOOL ｜ 确认复位（上升沿）
// [OUT] bLatched : BOOL ｜ TRUE = 达 N 次，报警锁存
// [OUT] nCount   : INT ｜ 当前窗口内计数
// [OUT] nTotal   : INT ｜ 自复位以来累计次数（趋势观察用）
// 调用示例 / usage:
//   fbIL(bEn := TRUE, bSignal := bCommsDrop, nNeed := 3, tWindow := T#10m, bAck := bAckBtn);
//   IF fbIL.bLatched THEN bWarnIntermittent := TRUE; END_IF;
// 扫描周期 / 100 ms（瞬时闪断可能只持续一个扫描周期，必须快于信号最小脉宽）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST + TON
// 测试状态 / test: 待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DiagIntermittentLatch
VAR_INPUT
    bEn     : BOOL;
    bSignal : BOOL;
    nNeed   : INT;
    tWindow : TIME;
    bAck    : BOOL;
END_VAR
VAR_OUTPUT
    bLatched : BOOL;
    nCount   : INT;
    nTotal   : INT;
END_VAR
VAR
    tonWin   : TON;
    bPrevSig : BOOL;
    bPrevAck : BOOL;
END_VAR

// 段 1｜确认复位
IF bAck AND (NOT bPrevAck) THEN
    bLatched := FALSE;
    nCount := 0;
    nTotal := 0;
    tonWin(IN := FALSE, PT := tWindow);
    bPrevAck := TRUE;
    bPrevSig := bSignal;
    RETURN;
END_IF;
bPrevAck := bAck;

// 段 2｜窗口计时：窗口到期仍未达 N 次则清零重来（防止长周期慢慢攒够）
tonWin(IN := bEn AND (NOT bLatched), PT := tWindow);
IF tonWin.Q AND (NOT bLatched) THEN
    nCount := 0;
    tonWin(IN := FALSE, PT := tWindow);
END_IF;

// 段 3｜上升沿计数（锁存后不再累加，保留饱和值便于判读）
IF bEn AND bSignal AND (NOT bPrevSig) AND (NOT bLatched) THEN
    nCount := nCount + 1;
    nTotal := nTotal + 1;
    IF nCount >= nNeed THEN
        bLatched := TRUE;
    END_IF;
END_IF;
bPrevSig := bSignal;
END_FUNCTION_BLOCK
