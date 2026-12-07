(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BusTieCloseSeq
 * 类型 (Type)           : FB（母联合闸顺序：条件 → 延时 → 合闸 → 判定）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 两段母线由不同电源供电、需要并列运行或转供时，母联合闸必须
 *                         在「两侧有压 + 准同期满足 + 无闭锁」都成立并稳定延时后执行；
 *                         合闸后判位置反馈，超时判失败。
 *                         现场价值：条件一满足就合闸，遇到同期在窗口边缘抖动会反复
 *                         冲击合闸回路；稳定延时是保护合闸线圈与触头的必要环节。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 5153（厂用电母线分段开关
 *                         合闸条件与同期要求）与 GB 50062（自动装置动作时限配合）
 *                         条文独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；rDt 秒积分。
 * 接口约定 (Contract)   : bLockout=TRUE 时任何状态都退回 0 并清命令（保护闭锁优先）；
 *                         条件在延时窗内一旦丢失即重新计时，不累积。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] bCloseReq    : BOOL ｜ 合闸请求（手动或自动转供触发）
// [IN   ] bBusAEnerg   : BOOL ｜ A 段母线有压
// [IN   ] bBusBEnerg   : BOOL ｜ B 段母线有压
// [IN   ] bSyncOk      : BOOL ｜ 准同期条件满足（来自 FC_DL_AtsSyncCheckWindow）
// [IN   ] bLockout     : BOOL ｜ 保护闭锁
// [IN   ] bTieFb       : BOOL ｜ 母联合位反馈
// [IN   ] rDt          : REAL ｜ 扫描间隔（秒）
// [IN   ] rStableSec   : REAL ｜ 条件稳定延时（秒）
// [IN   ] rOpSec       : REAL ｜ 合闸动作超时（秒）
// [OUT  ] bCmdClose    : BOOL ｜ 合闸命令
// [OUT  ] nState       : INT ｜ 0 待条件 / 1 稳定延时 / 2 合闸中 / 3 已合 / 4 失败 / 5 闭锁
// [OUT  ] bClosed      : BOOL ｜ 已合位
// [OUT  ] bFailed      : BOOL ｜ 合闸失败（锁存到请求撤销或复位）
// [OUT  ] rElapsed     : REAL ｜ 当前状态已持续秒数
// [OUT  ] nBlockReason : INT ｜ 1 闭锁 / 2 单侧无压 / 3 同期不满足 / 4 合闸超时
// 计算口径 / formula: 条件齐备持续 rStableSec 后发命令；rOpSec 内未见合位即失败
// 调用示例 / usage: fbTie(bEn := TRUE, bCloseReq := bTieReq, bBusAEnerg := bA,
//   bBusBEnerg := bB, bSyncOk := bSync, bLockout := bLock, bTieFb := bTieFb,
//   rDt := rScanDt, rStableSec := 3.0, rOpSec := 5.0);
//   IF fbTie.bCmdClose THEN 输出合闸 END_IF
// 扫描周期 / scan:    每周期调用（建议 20~50 ms 级），rDt 与任务周期一致
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_BusTieCloseSeq
VAR_INPUT
    bEn        : BOOL;
    bCloseReq  : BOOL;
    bBusAEnerg : BOOL;
    bBusBEnerg : BOOL;
    bSyncOk    : BOOL;
    bLockout   : BOOL;
    bTieFb     : BOOL;
    rDt        : REAL;
    rStableSec : REAL;
    rOpSec     : REAL;
END_VAR
VAR_OUTPUT
    bCmdClose    : BOOL;
    nState       : INT;
    bClosed      : BOOL;
    bFailed      : BOOL;
    rElapsed     : REAL;
    nBlockReason : INT;
END_VAR
VAR
    bFirst : BOOL;
    rStep  : REAL;
    rStb   : REAL;
    rOp    : REAL;
    bCond  : BOOL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bCmdClose := FALSE;
    nState := 0;
    bClosed := FALSE;
    bFailed := FALSE;
    rElapsed := 0.0;
    nBlockReason := 0;
END_IF;

rStep := rDt;
IF rStep < 0.0 THEN
    rStep := 0.0;
END_IF;
rStb := rStableSec;
IF rStb < 0.0 THEN
    rStb := 0.0;
END_IF;
rOp := rOpSec;
IF rOp <= 0.0 THEN
    rOp := 5.0;
END_IF;

IF NOT bEn THEN
    bCmdClose := FALSE;
    nState := 0;
    bClosed := FALSE;
    bFailed := FALSE;
    rElapsed := 0.0;
    nBlockReason := 0;
    RETURN;
END_IF;

(* 保护闭锁最高优先 *)
IF bLockout THEN
    bCmdClose := FALSE;
    nState := 5;
    bFailed := TRUE;
    nBlockReason := 1;
    rElapsed := 0.0;
    RETURN;
END_IF;

IF NOT bCloseReq THEN
    bCmdClose := FALSE;
    nState := 0;
    bFailed := FALSE;
    bClosed := bTieFb;
    nBlockReason := 0;
    rElapsed := 0.0;
    RETURN;
END_IF;

bCond := bBusAEnerg AND bBusBEnerg AND bSyncOk;

CASE nState OF
0:
    bCmdClose := FALSE;
    rElapsed := 0.0;
    IF NOT bBusAEnerg OR NOT bBusBEnerg THEN
        nBlockReason := 2;
    ELSIF NOT bSyncOk THEN
        nBlockReason := 3;
    ELSE
        nBlockReason := 0;
        nState := 1;
    END_IF;

1:
    IF bCond THEN
        rElapsed := rElapsed + rStep;
        IF rElapsed >= rStb THEN
            nState := 2;
            rElapsed := 0.0;
        END_IF;
    ELSE
        nState := 0;                           (* 条件丢失：重新计时 *)
        rElapsed := 0.0;
    END_IF;

2:
    bCmdClose := TRUE;
    rElapsed := rElapsed + rStep;
    IF bTieFb THEN
        nState := 3;
        bClosed := TRUE;
        rElapsed := 0.0;
    ELSIF rElapsed >= rOp THEN
        nState := 4;
        bFailed := TRUE;
        bCmdClose := FALSE;
        nBlockReason := 4;
    END_IF;

3:
    bCmdClose := FALSE;
    bClosed := TRUE;
    IF NOT bTieFb THEN
        nState := 0;                           (* 合位丢失，重新评估 *)
    END_IF;

4:
    bCmdClose := FALSE;
    bClosed := bTieFb;
    rElapsed := rElapsed + rStep;

ELSE
    nState := 0;
    bCmdClose := FALSE;
END_CASE;

END_FUNCTION_BLOCK
