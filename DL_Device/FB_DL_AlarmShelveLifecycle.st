(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmShelveLifecycle
 * 类型 (Type)           : FB（搁置申请 / 续期 / 到期自动恢复）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 报警临时搁置（shelve）的生命周期管理。现场大量「已知问题、
 *                         正在备件中」的报警每天重复弹窗，操作员习惯把整组报警屏蔽掉
 *                         然后忘记恢复——这才是真正的隐患。搁置机制给一个有期限的
 *                         临时静音：到期自动恢复，续期有次数上限，报警消失即取消。
 *                         强调：搁置只压制通知与记录降级，**不抑制联锁与保护动作**。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 ( alarm systems for the
 *                         process industries ) 关于 shelving 的时限与可追溯要求（§9）、
 *                         ISA-18.2 搁置不得绕过安全联锁的原则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         用 rDt 秒积分代替 TON，便于离线仿真与确定性复测。
 * 接口约定 (Contract)   : rDt 为调用方给出的真实扫描间隔（秒），必须每周期刷新；
 *                         搁置仅在报警存在时成立，报警消失立即取消；续期次数达 nMaxExtend
 *                         后 bExtendDeny 置位且不再延时。不改变任何控制输出。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] bAlarmActive : BOOL ｜ 报警当前存在
// [IN   ] bShelveReq   : BOOL ｜ 搁置申请（上升沿有效）
// [IN   ] bExtendReq   : BOOL ｜ 续期申请（上升沿有效）
// [IN   ] rDt          : REAL ｜ 扫描间隔（秒），必须 >0
// [IN   ] rLifeSec     : REAL ｜ 单次搁置时长（秒）
// [IN   ] nMaxExtend   : INT ｜ 允许续期次数上限（0 = 不允许续期）
// [OUT  ] bShelved     : BOOL ｜ 当前处于搁置中
// [OUT  ] bExpired     : BOOL ｜ 因到期而恢复（单周期脉冲）
// [OUT  ] bExtendDeny  : BOOL ｜ 续期被拒（次数用尽或未在搁置中）
// [OUT  ] rRemainSec   : REAL ｜ 剩余搁置时间（秒）
// [OUT  ] nExtendCount : INT ｜ 已续期次数
// [OUT  ] nState       : INT ｜ 0 空闲 / 1 搁置中 / 2 已到期
// 计算口径 / formula: rRemain 每周期减 rDt；<=0 即到期；续期把 rRemain 重置为 rLifeSec
// 调用示例 / usage: fbSh(bEn := TRUE, bAlarmActive := bHiTemp, bShelveReq := bShelveBtn,
//   bExtendReq := FALSE, rDt := rScanDt, rLifeSec := 1800.0, nMaxExtend := 2);
//   IF fbSh.bShelved THEN 仅记录不弹窗 ELSE 正常弹出 END_IF
// 扫描周期 / scan:   每周期调用；建议 100 ms 级任务，rDt 与任务周期一致
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmShelveLifecycle
VAR_INPUT
    bEn          : BOOL;
    bAlarmActive : BOOL;
    bShelveReq   : BOOL;
    bExtendReq   : BOOL;
    rDt          : REAL;
    rLifeSec     : REAL;
    nMaxExtend   : INT;
END_VAR
VAR_OUTPUT
    bShelved     : BOOL;
    bExpired     : BOOL;
    bExtendDeny  : BOOL;
    rRemainSec   : REAL;
    nExtendCount : INT;
    nState       : INT;
END_VAR
VAR
    bPrevShelve : BOOL;
    bPrevExtend : BOOL;
    bFirst      : BOOL;
    rLife       : REAL;
    rStep       : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrevShelve := bShelveReq;
    bPrevExtend := bExtendReq;
    bShelved := FALSE;
    bExpired := FALSE;
    bExtendDeny := FALSE;
    rRemainSec := 0.0;
    nExtendCount := 0;
    nState := 0;
END_IF;

bExpired := FALSE;
bExtendDeny := FALSE;

IF NOT bEn THEN
    bShelved := FALSE;
    rRemainSec := 0.0;
    nState := 0;
    bPrevShelve := bShelveReq;
    bPrevExtend := bExtendReq;
    RETURN;
END_IF;

(* 扫描间隔与时长做下限保护，避免除零与瞬到期 *)
rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;                             (* 长周期任务不应超过 60 s 粒度 *)
END_IF;

rLife := rLifeSec;
IF rLife < 1.0 THEN
    rLife := 1.0;
END_IF;

(* 报警消失：搁置立即取消（IEC 62682 要求搁置不得跨报警实例存活） *)
IF NOT bAlarmActive THEN
    bShelved := FALSE;
    rRemainSec := 0.0;
    nExtendCount := 0;
    nState := 0;
    bPrevShelve := bShelveReq;
    bPrevExtend := bExtendReq;
    RETURN;
END_IF;

(* 新搁置申请 *)
IF bShelveReq AND NOT bPrevShelve AND NOT bShelved THEN
    bShelved := TRUE;
    rRemainSec := rLife;
    nExtendCount := 0;
    nState := 1;
END_IF;

(* 续期 *)
IF bExtendReq AND NOT bPrevExtend THEN
    IF bShelved AND (nExtendCount < nMaxExtend) THEN
        rRemainSec := rLife;
        nExtendCount := nExtendCount + 1;
    ELSE
        bExtendDeny := TRUE;
    END_IF;
END_IF;

(* 倒计时 *)
IF bShelved THEN
    rRemainSec := rRemainSec - rStep;
    IF rRemainSec <= 0.0 THEN
        rRemainSec := 0.0;
        bShelved := FALSE;
        bExpired := TRUE;
        nState := 2;
    END_IF;
END_IF;

bPrevShelve := bShelveReq;
bPrevExtend := bExtendReq;

END_FUNCTION_BLOCK
