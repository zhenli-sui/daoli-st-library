(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AtsAutoTransferSeq
 * 类型 (Type)           : FB（双电源备自投顺序控制）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 工作电源失压后，按「确认失压 → 跳工作开关 → 等待熄弧间隔 →
 *                         合备用开关 → 判成功」的固定顺序完成备自投。每个状态都有
 *                         时限，任一环节超时即判失败并保持输出为安全侧。
 *                         现场价值：备自投失败最常见的原因是「失压确认太短被晃电误动」
 *                         与「跳合间隔不足导致弧光重燃」，把两个时间做成可整定参数，
 *                         比在现场反复改继电器可靠得多。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60947-6-1（自动转换开关
 *                         电器功能与试验要求）与 DL/T 5153（厂用电设计：备自投逻辑与
 *                         时限配合）关于失压确认、跳合间隔的条文独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         用 rDt 秒积分做时限，不依赖硬件定时器，便于离线仿真。
 * 接口约定 (Contract)   : 输出为「动作命令」不是「实际位置」，开关位置由反馈读取；
 *                         bAutoMode=FALSE 时任何状态都回到 0 且不输出命令（纯手动）。
 *                         备用侧同样失压时直接判失败，不做无意义切换。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL ｜ 使能
// [IN   ] bAutoMode   : BOOL ｜ 自动模式；FALSE 时退出并清命令
// [IN   ] bBusALive   : BOOL ｜ 工作电源（A）有压
// [IN   ] bBusBLive   : BOOL ｜ 备用电源（B）有压
// [IN   ] bBrkAFb     : BOOL ｜ A 开关合位反馈
// [IN   ] bBrkBFb     : BOOL ｜ B 开关合位反馈
// [IN   ] rDt         : REAL ｜ 扫描间隔（秒），必须 >0
// [IN   ] rConfirmSec : REAL ｜ 失压确认时间（秒），防晃电误动
// [IN   ] rGapSec     : REAL ｜ 跳闸到合闸的熄弧间隔（秒）
// [IN   ] rOpSec      : REAL ｜ 单步动作超时（秒）
// [OUT  ] bCmdOpenA   : BOOL ｜ 跳 A 命令（保持型）
// [OUT  ] bCmdCloseB  : BOOL ｜ 合 B 命令（保持型）
// [OUT  ] nState      : INT ｜ 0 正常 / 1 失压确认 / 2 跳 A / 3 熄弧等待 / 4 合 B / 5 已转供 / 6 失败
// [OUT  ] bTransferDone : BOOL ｜ 转供完成（B 供）
// [OUT  ] bFailed     : BOOL ｜ 转供失败（锁存到下次 A 恢复或复位）
// [OUT  ] rElapsed    : REAL ｜ 当前状态已持续秒数
// 计算口径 / formula: 每状态累计 rElapsed，超过对应时限即转移或判失败
// 调用示例 / usage: fbAts(bEn := TRUE, bAutoMode := bAuto, bBusALive := bA,
//   bBusBLive := bB, bBrkAFb := bAFb, bBrkBFb := bBFb, rDt := rScanDt,
//   rConfirmSec := 2.0, rGapSec := 0.5, rOpSec := 5.0);
//   IF fbAts.bCmdOpenA THEN 输出跳闸 END_IF
// 扫描周期 / scan:    每周期调用（建议 20~50 ms 级保护相关任务），rDt 与任务周期一致
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AtsAutoTransferSeq
VAR_INPUT
    bEn         : BOOL;
    bAutoMode   : BOOL;
    bBusALive   : BOOL;
    bBusBLive   : BOOL;
    bBrkAFb     : BOOL;
    bBrkBFb     : BOOL;
    rDt         : REAL;
    rConfirmSec : REAL;
    rGapSec     : REAL;
    rOpSec      : REAL;
END_VAR
VAR_OUTPUT
    bCmdOpenA     : BOOL;
    bCmdCloseB    : BOOL;
    nState        : INT;
    bTransferDone : BOOL;
    bFailed       : BOOL;
    rElapsed      : REAL;
END_VAR
VAR
    bFirst  : BOOL;
    rStep   : REAL;
    rCfm    : REAL;
    rGap    : REAL;
    rOp     : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bCmdOpenA := FALSE;
    bCmdCloseB := FALSE;
    nState := 0;
    bTransferDone := FALSE;
    bFailed := FALSE;
    rElapsed := 0.0;
END_IF;

rStep := rDt;
IF rStep < 0.0 THEN
    rStep := 0.0;
END_IF;

rCfm := rConfirmSec;
IF rCfm < 0.0 THEN
    rCfm := 0.0;
END_IF;
rGap := rGapSec;
IF rGap < 0.0 THEN
    rGap := 0.0;
END_IF;
rOp := rOpSec;
IF rOp <= 0.0 THEN
    rOp := 5.0;
END_IF;

IF (NOT bEn) OR (NOT bAutoMode) THEN
    bCmdOpenA := FALSE;
    bCmdCloseB := FALSE;
    nState := 0;
    bTransferDone := FALSE;
    bFailed := FALSE;
    rElapsed := 0.0;
    RETURN;
END_IF;

(* A 侧恢复且当前在 B 供或失败：复位回正常态，由返回逻辑接管 *)
IF bBusALive AND ((nState = 5) OR (nState = 6)) THEN
    IF bBrkAFb THEN
        bCmdOpenA := FALSE;
        bCmdCloseB := FALSE;
        nState := 0;
        bTransferDone := FALSE;
        bFailed := FALSE;
        rElapsed := 0.0;
        RETURN;
    END_IF;
END_IF;

CASE nState OF
0:  (* 正常：A 有压且 A 合位 *)
    bCmdOpenA := FALSE;
    bCmdCloseB := FALSE;
    rElapsed := 0.0;
    IF NOT bBusALive THEN
        nState := 1;
    END_IF;

1:  (* 失压确认 *)
    rElapsed := rElapsed + rStep;
    IF bBusALive AND bBrkAFb THEN
        nState := 0;                           (* 晃电返回，不动作 *)
        rElapsed := 0.0;
    ELSIF rElapsed >= rCfm THEN
        IF NOT bBusBLive THEN
            nState := 6;                       (* 备用无压：切换无意义 *)
            bFailed := TRUE;
        ELSE
            nState := 2;
            rElapsed := 0.0;
        END_IF;
    END_IF;

2:  (* 跳 A，等待分位反馈 *)
    bCmdOpenA := TRUE;
    rElapsed := rElapsed + rStep;
    IF NOT bBrkAFb THEN
        nState := 3;
        rElapsed := 0.0;
    ELSIF rElapsed >= rOp THEN
        nState := 6;
        bFailed := TRUE;
    END_IF;

3:  (* 熄弧间隔 *)
    rElapsed := rElapsed + rStep;
    IF rElapsed >= rGap THEN
        nState := 4;
        rElapsed := 0.0;
    END_IF;

4:  (* 合 B，等待合位反馈 *)
    bCmdCloseB := TRUE;
    rElapsed := rElapsed + rStep;
    IF bBrkBFb THEN
        nState := 5;
        bTransferDone := TRUE;
        rElapsed := 0.0;
    ELSIF (NOT bBusBLive) OR (rElapsed >= rOp) THEN
        nState := 6;
        bFailed := TRUE;
        bCmdCloseB := FALSE;
    END_IF;

5:  (* 已转供，保持 B 合 *)
    bCmdOpenA := TRUE;
    bCmdCloseB := TRUE;

6:  (* 失败：命令回到安全侧 *)
    bCmdCloseB := FALSE;
    rElapsed := rElapsed + rStep;

ELSE
    nState := 0;                               (* 非法状态兜底 *)
    bCmdOpenA := FALSE;
    bCmdCloseB := FALSE;
END_CASE;

END_FUNCTION_BLOCK
