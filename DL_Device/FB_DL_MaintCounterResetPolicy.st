(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintCounterResetPolicy
 * 类型 (Type)           : FB（维保计数器复位策略与留痕）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 维保计数器的复位判定。现场三种做法混着用：人工按一下复位、
 *                         按运行小时自动复位、按动作次数自动复位。混用时最大的坑是
 *                         「自动复位把人工复位还没做的保养抹掉」——计数器归零了，谁
 *                         也不知道上次到底换没换。本件把三种策略显式化，输出复位原因码
 *                         并把复位时刻的读数留存，形成可追溯的保养台账。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14224 设备维护数据记录、
 *                         IEC 60300-3-11 以可靠性为中心的维护（RCM）计数基准要求独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : nPolicy 0 = 仅人工；1 = 工时自动；2 = 次数自动；3 = 两者任一。
 *                         复位为单周期脉冲（bReset），原因码 nReason 1 人工 / 2 工时 / 3 次数。
 *                         复位后进入 rLockSec 锁定，防止同一保养被连续计数触发两次。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL ｜ 使能
// [IN   ] rDt        : REAL ｜ 扫描间隔（秒），用于锁定计时
// [IN   ] bManualReq : BOOL ｜ 人工复位申请（上升沿）
// [IN   ] nPolicy    : INT ｜ 复位策略 0/1/2/3
// [IN   ] rRunHours  : REAL ｜ 自上次复位累计运行小时
// [IN   ] dCycles    : DINT ｜ 自上次复位累计动作次数
// [IN   ] rHourLimit : REAL ｜ 工时上限（小时）
// [IN   ] dCycLimit  : DINT ｜ 次数上限
// [IN   ] rLockSec   : REAL ｜ 复位后锁定时间（秒）
// [OUT  ] bReset     : BOOL ｜ 复位脉冲（单周期）
// [OUT  ] nReason    : INT ｜ 0 无 / 1 人工 / 2 工时 / 3 次数 / 4 锁定期拒绝
// [OUT  ] nResetCnt  : INT ｜ 累计复位次数
// [OUT  ] rLastHours : REAL ｜ 上次复位时的运行小时读数
// [OUT  ] bLocked    : BOOL ｜ 当前处于复位锁定
// 计算口径 / formula: 策略判定 → 触发即输出脉冲；锁定期内一律 nReason := 4 且不复位
// 调用示例 / usage: fbMr(bEn := TRUE, rDt := rScanDt, bManualReq := bMaintBtn, nPolicy := 3,
//   rRunHours := rHours, dCycles := dCnt, rHourLimit := 2000.0, dCycLimit := 500000);
//   IF fbMr.bReset THEN 保存 rLastHours 到保养记录 END_IF
// 扫描周期 / scan:   每周期调用；锁定计时按 rDt 积分
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintCounterResetPolicy
VAR_INPUT
    bEn        : BOOL;
    rDt        : REAL;
    bManualReq : BOOL;
    nPolicy    : INT;
    rRunHours  : REAL;
    dCycles    : DINT;
    rHourLimit : REAL;
    dCycLimit  : DINT;
    rLockSec   : REAL;
END_VAR
VAR_OUTPUT
    bReset     : BOOL;
    nReason    : INT;
    nResetCnt  : INT;
    rLastHours : REAL;
    bLocked    : BOOL;
END_VAR
VAR
    bFirst   : BOOL;
    bPrevReq : BOOL;
    rStep    : REAL;
    rLock    : REAL;
    bAuto    : BOOL;
    nAutoRsn : INT;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrevReq := bManualReq;
    bReset := FALSE;
    nReason := 0;
    nResetCnt := 0;
    rLastHours := 0.0;
    bLocked := FALSE;
    rLock := 0.0;
END_IF;

bReset := FALSE;
nReason := 0;

IF NOT bEn THEN
    bPrevReq := bManualReq;
    RETURN;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

(* 锁定倒计时 *)
IF rLock > 0.0 THEN
    rLock := rLock - rStep;
    IF rLock <= 0.0 THEN
        rLock := 0.0;
    END_IF;
END_IF;
bLocked := rLock > 0.0;

(* 自动策略判定 *)
bAuto := FALSE;
nAutoRsn := 0;
IF (nPolicy = 1) OR (nPolicy = 3) THEN
    IF (rHourLimit > 0.0) AND (rRunHours >= rHourLimit) THEN
        bAuto := TRUE;
        nAutoRsn := 2;
    END_IF;
END_IF;
IF (nPolicy = 2) OR (nPolicy = 3) THEN
    IF (dCycLimit > 0) AND (dCycles >= dCycLimit) THEN
        bAuto := TRUE;
        IF nAutoRsn = 0 THEN
            nAutoRsn := 3;
        END_IF;
    END_IF;
END_IF;

IF bLocked THEN
    (* 锁定期内任何复位请求都被记录为拒绝，便于发现「策略打架」 *)
    IF (bManualReq AND NOT bPrevReq) OR bAuto THEN
        nReason := 4;
    END_IF;
    bPrevReq := bManualReq;
    RETURN;
END_IF;

IF bManualReq AND NOT bPrevReq THEN
    bReset := TRUE;
    nReason := 1;
ELSIF bAuto THEN
    bReset := TRUE;
    nReason := nAutoRsn;
END_IF;

IF bReset THEN
    rLastHours := rRunHours;
    IF nResetCnt < 32000 THEN
        nResetCnt := nResetCnt + 1;
    END_IF;
    rLock := rLockSec;
    IF rLock < 0.0 THEN
        rLock := 0.0;
    END_IF;
    bLocked := rLock > 0.0;
END_IF;

bPrevReq := bManualReq;

END_FUNCTION_BLOCK
