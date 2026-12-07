(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmOnDelayConfirm
 * 类型 (Type)           : FB（TON 状态机，跨周期保持）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 报警延时确认：输入持续为真达到设定时长才置报警，中途消失则计时
 *                         归零。用于压力波动、料位晃动、变频器瞬时过流这类「真扰动但
 *                         不该立刻停机」的场合，避免每班几十条瞬时报警淹没有效信息。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 第 8 章「报警延时与
 *                         死区（on-delay / deadband）设计」与 IEC 61131-3 第 3 版 TON
 *                         定时器语义；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅依赖标准 TON（各平台均有且语义一致），零厂商方言。
 * 接口约定 (Contract)   : tDelay ≤ 0 时退化为直通（bOut 立即跟随 bIn），便于调试期旁路；
 *                         bEn=FALSE 时输出清并复位计时，重新使能后必须重新满足延时。
 *                         本块只做「确认」，确认后是否锁存由上层决定（见 AlarmAckLatch）。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn     : BOOL ｜ 使能；FALSE 时清输出并停表
// [IN   ] bIn     : BOOL ｜ 原始报警条件（瞬时量越限比较结果）
// [IN   ] tDelay  : TIME ｜ 确认延时，如 T#3S；≤0 退化为直通
// [OUT  ] bOut    : BOOL ｜ 确认后的报警位（已满足延时）
// [OUT  ] bPending : BOOL ｜ TRUE = 条件已成立但尚未到延时（HMI 可显示「确认中」）
// [OUT  ] tElapsed : TIME ｜ 当前已累计的确认时长（诊断/整定用）
// 状态机 / state: IDLE（无条件）→ PENDING（计时中）→ CONFIRMED（bOut=TRUE）；
//   条件消失从任一态回 IDLE，计时清零；使能撤销回 IDLE
// 调用示例 / usage: fbOD(bEn := TRUE, bIn := fPress > fPressHi, tDelay := T#3S);
//   bAlarm := fbOD.bOut;   // HMI 另接 fbOD.bPending 显示「确认中」
// 扫描周期 / scan:  必须每扫描调用一次（TON 依赖连续调用推进）；建议置于报警处理任务
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmOnDelayConfirm
VAR_INPUT
    bEn    : BOOL;
    bIn    : BOOL;
    tDelay : TIME;
END_VAR
VAR_OUTPUT
    bOut     : BOOL;
    bPending : BOOL;
    tElapsed : TIME;
END_VAR
VAR
    tonC : TON;
END_VAR

IF (NOT bEn) THEN
    bOut := FALSE;
    bPending := FALSE;
    tElapsed := T#0S;
    tonC(IN := FALSE, PT := tDelay);
    RETURN;
END_IF;

IF tDelay <= T#0S THEN
    bOut := bIn;                                 (* 直通：延时配 0 即旁路 *)
    bPending := FALSE;
    tElapsed := T#0S;
    tonC(IN := FALSE, PT := tDelay);
    RETURN;
END_IF;

IF bOut THEN
    (* 已确认：条件消失立即回落，不再计延时 *)
    IF NOT bIn THEN
        bOut := FALSE;
        bPending := FALSE;
        tElapsed := T#0S;
        tonC(IN := FALSE, PT := tDelay);
    ELSE
        bPending := FALSE;
        tElapsed := tDelay;
        tonC(IN := FALSE, PT := tDelay);
    END_IF;
    RETURN;
END_IF;

bPending := bIn;
tonC(IN := bIn, PT := tDelay);
tElapsed := tonC.ET;

IF tonC.Q THEN
    bOut := TRUE;
    bPending := FALSE;
END_IF;

END_FUNCTION_BLOCK
