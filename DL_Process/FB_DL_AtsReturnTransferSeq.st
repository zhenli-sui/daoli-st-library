(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AtsReturnTransferSeq
 * 类型 (Type)           : FB（备自投返回：工作电源恢复后切回）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 备用电源供电期间工作电源恢复，需按「确认稳定 → 跳备用 →
 *                         熄弧间隔 → 合工作 → 判成功」切回。刻意做成与投入分离的
 *                         独立环节，并有「返回使能」开关：很多现场为了不让负载
 *                         反复切换，宁可长期由备用供电，此时必须能关掉返回逻辑。
 *                         现场价值：返回逻辑若不设稳定确认时间，恢复瞬间的电压凹陷
 *                         会造成来回倒切，比不返回更糟。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60947-6-1（ATSE 返回转换
 *                         与延时要求）与 DL/T 5153（厂用电备用电源返回逻辑）条文
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；rDt 秒积分。
 * 接口约定 (Contract)   : 仅在 bOnB=TRUE（当前由 B 供电）时启动；bReturnEn=FALSE 时
 *                         立即回空闲且不输出命令。返回成功后保持 B 分、A 合。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL ｜ 使能
// [IN   ] bReturnEn  : BOOL ｜ 允许返回（FALSE = 长期由备用供电）
// [IN   ] bOnB       : BOOL ｜ 当前由 B 供电（B 合位且 A 分位）
// [IN   ] bBusALive  : BOOL ｜ 工作电源 A 有压
// [IN   ] bBrkBFb    : BOOL ｜ B 开关合位反馈
// [IN   ] bBrkAFb    : BOOL ｜ A 开关合位反馈
// [IN   ] rDt        : REAL ｜ 扫描间隔（秒）
// [IN   ] rStableSec : REAL ｜ 恢复稳定确认时间（秒）
// [IN   ] rGapSec    : REAL ｜ 熄弧间隔（秒）
// [IN   ] rOpSec     : REAL ｜ 单步超时（秒）
// [OUT  ] bCmdOpenB  : BOOL ｜ 跳 B 命令
// [OUT  ] bCmdCloseA : BOOL ｜ 合 A 命令
// [OUT  ] nState     : INT ｜ 0 空闲 / 1 稳定确认 / 2 跳 B / 3 熄弧等待 / 4 合 A / 5 已返回 / 6 失败
// [OUT  ] bReturned  : BOOL ｜ 已切回 A
// [OUT  ] bFailed    : BOOL ｜ 返回失败（锁存）
// [OUT  ] rElapsed   : REAL ｜ 当前状态已持续秒数
// 计算口径 / formula: 稳定确认期内 A 一旦失压即回 0，重新计时
// 调用示例 / usage: fbRet(bEn := TRUE, bReturnEn := bAllowReturn, bOnB := bOnB,
//   bBusALive := bA, bBrkBFb := bBFb, bBrkAFb := bAFb, rDt := rScanDt,
//   rStableSec := 10.0, rGapSec := 0.5, rOpSec := 5.0);
// 扫描周期 / scan:    每周期调用（建议 20~50 ms 级），rDt 与任务周期一致
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AtsReturnTransferSeq
VAR_INPUT
    bEn        : BOOL;
    bReturnEn  : BOOL;
    bOnB       : BOOL;
    bBusALive  : BOOL;
    bBrkBFb    : BOOL;
    bBrkAFb    : BOOL;
    rDt        : REAL;
    rStableSec : REAL;
    rGapSec    : REAL;
    rOpSec     : REAL;
END_VAR
VAR_OUTPUT
    bCmdOpenB  : BOOL;
    bCmdCloseA : BOOL;
    nState     : INT;
    bReturned  : BOOL;
    bFailed    : BOOL;
    rElapsed   : REAL;
END_VAR
VAR
    bFirst : BOOL;
    rStep  : REAL;
    rStb   : REAL;
    rGap   : REAL;
    rOp    : REAL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bCmdOpenB := FALSE;
    bCmdCloseA := FALSE;
    nState := 0;
    bReturned := FALSE;
    bFailed := FALSE;
    rElapsed := 0.0;
END_IF;

rStep := rDt;
IF rStep < 0.0 THEN
    rStep := 0.0;
END_IF;
rStb := rStableSec;
IF rStb < 0.0 THEN
    rStb := 0.0;
END_IF;
rGap := rGapSec;
IF rGap < 0.0 THEN
    rGap := 0.0;
END_IF;
rOp := rOpSec;
IF rOp <= 0.0 THEN
    rOp := 5.0;
END_IF;

IF (NOT bEn) OR (NOT bReturnEn) OR (NOT bOnB) THEN
    bCmdOpenB := FALSE;
    bCmdCloseA := FALSE;
    nState := 0;
    bReturned := FALSE;
    bFailed := FALSE;
    rElapsed := 0.0;
    RETURN;
END_IF;

CASE nState OF
0:  (* 空闲：A 有压即开始稳定确认 *)
    rElapsed := 0.0;
    IF bBusALive AND bBrkBFb AND (NOT bBrkAFb) THEN
        nState := 1;
    END_IF;

1:  (* 稳定确认：期间 A 失压立即回 0 *)
    rElapsed := rElapsed + rStep;
    IF NOT bBusALive THEN
        nState := 0;
        rElapsed := 0.0;
    ELSIF rElapsed >= rStb THEN
        nState := 2;
        rElapsed := 0.0;
    END_IF;

2:  (* 跳 B *)
    bCmdOpenB := TRUE;
    rElapsed := rElapsed + rStep;
    IF NOT bBrkBFb THEN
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

4:  (* 合 A *)
    bCmdCloseA := TRUE;
    rElapsed := rElapsed + rStep;
    IF bBrkAFb THEN
        nState := 5;
        bReturned := TRUE;
        rElapsed := 0.0;
    ELSIF (NOT bBusALive) OR (rElapsed >= rOp) THEN
        nState := 6;
        bFailed := TRUE;
        bCmdCloseA := FALSE;
    END_IF;

5:  (* 已返回：A 失压则重新进入投入逻辑（由 AutoTransfer 接管），此处回 0 *)
    bCmdOpenB := FALSE;
    bCmdCloseA := TRUE;
    IF NOT bBusALive THEN
        nState := 0;
        bReturned := FALSE;
    END_IF;

6:  (* 失败：清命令，等待人工 *)
    bCmdOpenB := FALSE;
    bCmdCloseA := FALSE;
    rElapsed := rElapsed + rStep;

ELSE
    nState := 0;
    bCmdOpenB := FALSE;
    bCmdCloseA := FALSE;
END_CASE;

END_FUNCTION_BLOCK
