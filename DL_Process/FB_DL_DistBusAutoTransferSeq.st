(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DistBusAutoTransferSeq
 * 类型 (Type)           : FB（状态机 + 双定时器，跨周期保持）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（备自投 BZT）
 * 功能 (Function)       :
 *   低压母线备用电源自动投入时序（备自投/BZT）：工作进线失压 → 延时确认 → 跳工作进线
 *   → 等一段死区时间（躲过电动机残压与断路器机械时间）→ 合母联 → 校验母线电压是否恢复
 *   → 恢复不了就判失败并把故障状态交出去，不反复重合。
 *   为什么不直接「失压就合母联」：残压未衰减时合闸等于非同期并列，母线上的电动机群
 *   会受一次反冲击，这是现场最常见的备自投误动后果。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 526 备用电源自动投入装置
 *                         技术条件（失压延时、死区时间、只动作一次、失败闭锁）、
 *                         GB 50054 低压配电设计规范（双电源切换与机械/电气联锁）、
 *                         GB/T 7261 继电保护和安全自动装置基本试验方法；逻辑自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
 *                         只用标准 TON，不依赖厂商切换模块
 * 接口约定 (Contract)   : 只在 bEnable 且无 bInhibit 时动作；一次失压事件只动作一次，
 *                         必须 bReset 上升沿才重新武装（防「跳-合-再跳」振荡）；
 *                         断路器状态由外部辅助触点回读（bWorkClosed / bTieClosed），
 *                         本件不做「指令下发即认为动作完成」的假设
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 状态码 / states:
//   0  监视（工作进线有压、母联分位）
//   10 失压确认计时（tonDetect 走 tDelay）
//   20 已跳工作进线，等死区（tonGap 走 tGap）
//   30 已发合母联令，等电压恢复（bsRecoverT 计 tVerify）
//   40 切换成功（保持，直到 bReset）
//   90 切换失败（闭锁，直到 bReset）
// 调用示例 / usage:
//   fbBzt(bEnable := TRUE, bInhibit := bGenBlock, bWorkVoltOk := bIn1Live,
//         bStandbyVoltOk := bTieLive, bWorkClosed := bQ1Aux, bTieClosed := bQF2Aux,
//         tDelay := T#1s, tGap := T#300ms, tVerify := T#2s, bReset := bResetBtn);
//   IF fbBzt.bCloseTie THEN 合母联线圈 := TRUE; END_IF;
// 扫描周期 / 10 ms（失压确认与死区计时精度要求；比断路器机械时间小一个量级）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST + 标准 TON
// 测试状态 / test: 待执行（仅过静态编译闸；时序须在仿真台按真实断路器时间核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DistBusAutoTransferSeq
VAR_INPUT
    bEnable         : BOOL;   // 备自投投入（软压板）
    bInhibit        : BOOL;   // 闭锁（发电机并网、检修、手动方式等）
    bWorkVoltOk     : BOOL;   // 工作进线有压
    bStandbyVoltOk  : BOOL;   // 备用电源有压
    bWorkClosed     : BOOL;   // 工作进线断路器合位（辅助触点回读）
    bTieClosed      : BOOL;   // 母联断路器合位（辅助触点回读）
    tDelay          : TIME;   // 失压确认延时，典型 T#0.5s~T#2s
    tGap            : TIME;   // 跳闸到合母联的死区时间，典型 T#200ms~T#500ms
    tVerify         : TIME;   // 合闸后电压恢复确认时间，典型 T#2s
    bReset          : BOOL;   // 复位（上升沿清状态并重新武装）
END_VAR
VAR_OUTPUT
    bTripWork    : BOOL;   // 跳工作进线令
    bCloseTie    : BOOL;   // 合母联令
    nState       : INT;    // 状态码，见头注
    bDone        : BOOL;   // TRUE = 切换成功并保持
    bFailed      : BOOL;   // TRUE = 切换失败并闭锁
    bArmed       : BOOL;   // TRUE = 可动作（已武装且未闭锁）
    tStateElapsed: TIME;   // 当前状态已持续时间（诊断用）
END_VAR
VAR
    tonDetect : TON;      // 失压确认
    tonGap    : TON;      // 死区
    tonVerify : TON;      // 恢复确认
    bPrevRst  : BOOL;
    bPrevVolt : BOOL;     // 上周期工作进线有压
    bTripped  : BOOL;     // 本事件已发过跳闸令
END_VAR

// 段 1｜复位与武装（一次事件只动作一次，靠 bArmed 而非定时器防重）
IF bReset AND (NOT bPrevRst) THEN
    bTripWork := FALSE;
    bCloseTie := FALSE;
    nState := 0;
    bDone := FALSE;
    bFailed := FALSE;
    bTripped := FALSE;
    tonDetect(IN := FALSE, PT := tDelay);
    tonGap(IN := FALSE, PT := tGap);
    tonVerify(IN := FALSE, PT := tVerify);
    bPrevRst := TRUE;
    bPrevVolt := bWorkVoltOk;
    bArmed := bEnable AND (NOT bInhibit);
    tStateElapsed := T#0s;
    RETURN;
END_IF;
bPrevRst := bReset;

bArmed := bEnable AND (NOT bInhibit) AND (NOT bFailed) AND (NOT bDone);

// 段 2｜非投入态：强制回监视位，不残留指令
IF (NOT bArmed) AND (nState <> 40) AND (nState <> 90) THEN
    bTripWork := FALSE;
    bCloseTie := FALSE;
    nState := 0;
    tonDetect(IN := FALSE, PT := tDelay);
    tonGap(IN := FALSE, PT := tGap);
    tonVerify(IN := FALSE, PT := tVerify);
    tStateElapsed := T#0s;
    bPrevVolt := bWorkVoltOk;
ELSE
    CASE nState OF
    0:  // 监视
        bTripWork := FALSE;
        bCloseTie := FALSE;
        tStateElapsed := T#0s;
        IF (NOT bWorkVoltOk) AND bStandbyVoltOk THEN
            nState := 10;
            tonDetect(IN := TRUE, PT := tDelay);
        END_IF;

    10: // 失压确认
        tonDetect(IN := TRUE, PT := tDelay);
        tStateElapsed := tonDetect.ET;
        // 电压回来了 = 瞬时跌落，直接退回监视，不动作
        IF bWorkVoltOk OR (NOT bStandbyVoltOk) THEN
            tonDetect(IN := FALSE, PT := tDelay);
            nState := 0;
        ELSIF tonDetect.Q THEN
            bTripWork := TRUE;
            bTripped := TRUE;
            nState := 20;
            tonGap(IN := TRUE, PT := tGap);
        END_IF;

    20: // 已发跳闸令，等死区
        bTripWork := TRUE;
        tonGap(IN := TRUE, PT := tGap);
        tStateElapsed := tonGap.ET;
        IF tonGap.Q THEN
            // 只有工作进线确实跳开才允许合母联（辅助触点回读，不信指令）
            IF (NOT bWorkClosed) AND (NOT bTieClosed) THEN
                bTripWork := FALSE;
                bCloseTie := TRUE;
                nState := 30;
                tonVerify(IN := TRUE, PT := tVerify);
            ELSIF bWorkClosed THEN
                bFailed := TRUE;
                nState := 90;
            END_IF;
        END_IF;

    30: // 等你母线电压恢复
        bCloseTie := TRUE;
        tonVerify(IN := TRUE, PT := tVerify);
        tStateElapsed := tonVerify.ET;
        IF tonVerify.Q THEN
            IF bTieClosed AND bStandbyVoltOk THEN
                bCloseTie := FALSE;
                bDone := TRUE;
                nState := 40;
            ELSE
                bCloseTie := FALSE;
                bFailed := TRUE;
                nState := 90;
            END_IF;
        END_IF;

    40: // 成功保持
        bTripWork := FALSE;
        bCloseTie := FALSE;
        tStateElapsed := T#0s;

    90: // 失败闭锁
        bTripWork := FALSE;
        bCloseTie := FALSE;
        tStateElapsed := T#0s;

    ELSE
        nState := 0;
    END_CASE;
END_IF;

bPrevVolt := bWorkVoltOk;
END_FUNCTION_BLOCK
