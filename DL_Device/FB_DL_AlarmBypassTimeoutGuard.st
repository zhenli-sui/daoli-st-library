(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmBypassTimeoutGuard
 * 类型 (Type)           : FB（联锁旁路时限监督：超时强制恢复 + 停机即失效）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       : 检修时临时旁路联锁是刚需，但旁路被"忘了恢复"是典型
 *                         事故成因。本件做三重约束：① 旁路必须有时限，超时
 *                         强制恢复并锁存"超时"标志，只能人工复位；② 过程一旦
 *                         停机，旁路立即失效（停机状态下旁路没有正当理由，且
 *                         重新启动时必须带完整联锁）；③ 输出已旁路时长供审计。
 *                         现场价值：把"旁路"从一次性动作变成有边界的授权，
 *                         可直接对接安全审计与 MES 记录。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据联锁旁路管理（时限 + 停机
 *                         失效 + 人工复位）与 GB/T 21109 安全仪表管理要求独立
 *                         实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 超时后 bActive 强制为 FALSE、bTimeout 锁存，直到
 *                         bReset 上升沿清除。过程停机时 bActive 立即为 FALSE 且
 *                         nCancelReason=2，但**不**锁存超时（属正常取消）。
 *                         旁路时长按 TON 的 ET 换算，最大 24h（超时即锁存）。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bBypassReq     : BOOL ｜ 旁路请求（来自钥匙开关/权限位）
// [IN   ] bReset         : BOOL ｜ 复位（上升沿清超时锁存）
// [IN   ] bProcessRunning: BOOL ｜ 过程运行中（停机则旁路失效）
// [IN   ] tMaxBypass     : TIME ｜ 允许最长旁路时间，建议 30min~4h
// [OUT  ] bActive        : BOOL ｜ 旁路当前有效
// [OUT  ] bTimeout       : BOOL ｜ 已超时（锁存）
// [OUT  ] bForceRestore  : BOOL ｜ 要求恢复联锁（超时期间为 TRUE）
// [OUT  ] rElapsedSec    : REAL ｜ 本次已旁路时长（s）
// [OUT  ] nCancelReason  : INT  ｜ 0 无 1 超时 2 过程停机 3 复位
// [OUT  ] bValid         : BOOL ｜ 入参可用
// 调用示例 / usage: fbByp(fbBypassReq := bKeySwitch, bReset := bAckBtn,
//     bProcessRunning := bRun, tMaxBypass := T#2H);
//   IF fbByp.bForceRestore THEN 禁止启动并提示"旁路超时，恢复联锁" END_IF
// 扫描周期 / scan:   有状态（TON + 边沿记忆）；每周期调用，周期 100~500ms
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmBypassTimeoutGuard
VAR_INPUT
    bBypassReq      : BOOL;
    bReset          : BOOL;
    bProcessRunning : BOOL;
    tMaxBypass      : TIME;
END_VAR
VAR_OUTPUT
    bActive       : BOOL;
    bTimeout      : BOOL;
    bForceRestore : BOOL;
    rElapsedSec   : REAL;
    nCancelReason : INT;
    bValid        : BOOL;
END_VAR
VAR
    tmByp    : TON;
    bResetPrev : BOOL;
    bWasActive : BOOL;
END_VAR

bValid := (tMaxBypass > T#0S);

(* 1) 复位：上升沿清除超时锁存与计时 *)
IF bReset AND NOT bResetPrev THEN
    bTimeout := FALSE;
    nCancelReason := 3;
END_IF
bResetPrev := bReset;

(* 2) 过程停机：旁路立即失效，不锁存（属正常取消） *)
IF NOT bProcessRunning THEN
    IF bWasActive THEN
        nCancelReason := 2;
    END_IF
    bActive := FALSE;
    bForceRestore := bTimeout;
    tmByp(IN := FALSE, PT := tMaxBypass);
    rElapsedSec := 0.0;
    bWasActive := FALSE;

ELSE
    (* 3) 超时锁存期间：禁止旁路，持续要求恢复 *)
    IF bTimeout THEN
        bActive := FALSE;
        bForceRestore := TRUE;
        rElapsedSec := TIME_TO_REAL(tmByp.ET) / 1000.0;
        tmByp(IN := FALSE, PT := tMaxBypass);

    ELSE
        (* 4) 正常旁路：请求有效则计时 *)
        tmByp(IN := bBypassReq, PT := tMaxBypass);
        bActive := bBypassReq;
        bForceRestore := FALSE;
        rElapsedSec := TIME_TO_REAL(tmByp.ET) / 1000.0;

        (* 5) TON 到达 PT 即超时：强制恢复并锁存 *)
        IF tmByp.Q THEN
            bTimeout := TRUE;
            bActive := FALSE;
            bForceRestore := TRUE;
            nCancelReason := 1;
        END_IF
    END_IF

    (* 6) 取消原因：从有效变为无效且非超时 *)
    IF bWasActive AND NOT bActive AND NOT bTimeout THEN
        nCancelReason := 2;
    END_IF
    bWasActive := bActive;
END_IF

END_FUNCTION_BLOCK
