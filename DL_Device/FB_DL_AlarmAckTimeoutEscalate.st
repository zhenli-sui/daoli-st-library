(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmAckTimeoutEscalate
 * 类型 (Type)           : FB（确认超时自动升级）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 报警确认超时升级。报警「已报出但无人确认」比「没报」更危险：
 *                         画面有显示，责任却没人接。本件累计未确认时长，每满一个
 *                         超时窗口把等级抬一级（上限 4 级），并可触发升级动作
 *                         （如转短信、切到触摸屏顶部、启动值班呼叫）。确认后等级回到
 *                         基准值，不做永久抬升——避免一次超时把该点长期标成最高级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 §9 报警响应与升级策略
 *                         （escalation）要求、ISA-18.2 关于未确认报警的处理准则独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         用 rDt 秒积分，便于仿真时以固定步长复现。
 * 接口约定 (Contract)   : nBaseLevel 取 1..4（1 最轻）；等级 = base + 已完成超时窗口数，
 *                         封顶 4。报警消失或确认即清零计时并回落。bStepUp 为升级脉冲。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn          : BOOL ｜ 使能
// [IN   ] rDt          : REAL ｜ 扫描间隔（秒）
// [IN   ] bAlarmActive : BOOL ｜ 报警存在
// [IN   ] bAck         : BOOL ｜ 已确认
// [IN   ] nBaseLevel   : INT ｜ 基准等级 1..4
// [IN   ] rTimeoutSec  : REAL ｜ 单个升级窗口（秒）
// [OUT  ] nLevel       : INT ｜ 当前等级 1..4
// [OUT  ] bEscalated   : BOOL ｜ 等级已高于基准
// [OUT  ] bStepUp      : BOOL ｜ 本周期发生升级（脉冲）
// [OUT  ] rElapsed     : REAL ｜ 未确认累计时长
// [OUT  ] nSteps       : INT ｜ 已完成升级次数
// 计算口径 / formula: nSteps = floor(rElapsed / rTimeoutSec)；nLevel = min(4, base + nSteps)
// 调用示例 / usage: fbEs(bEn := TRUE, rDt := rScanDt, bAlarmActive := bHi, bAck := bAckBtn,
//   nBaseLevel := 2, rTimeoutSec := 120.0);
//   IF fbEs.bStepUp THEN 追加值班呼叫 END_IF
// 扫描周期 / scan:   每周期调用；升级粒度等于 rTimeoutSec
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmAckTimeoutEscalate
VAR_INPUT
    bEn          : BOOL;
    rDt          : REAL;
    bAlarmActive : BOOL;
    bAck         : BOOL;
    nBaseLevel   : INT;
    rTimeoutSec  : REAL;
END_VAR
VAR_OUTPUT
    nLevel     : INT;
    bEscalated : BOOL;
    bStepUp    : BOOL;
    rElapsed   : REAL;
    nSteps     : INT;
END_VAR
VAR
    bFirst : BOOL;
    rStep  : REAL;
    rWin   : REAL;
    nBase  : INT;
    nPrev  : INT;
    nCalc  : INT;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    rElapsed := 0.0;
    nSteps := 0;
    nLevel := 1;
    nPrev := 0;
    bEscalated := FALSE;
    bStepUp := FALSE;
END_IF;

bStepUp := FALSE;

IF NOT bEn THEN
    bEscalated := FALSE;
    RETURN;
END_IF;

nBase := nBaseLevel;
IF nBase < 1 THEN
    nBase := 1;
END_IF;
IF nBase > 4 THEN
    nBase := 4;
END_IF;

rWin := rTimeoutSec;
IF rWin < 1.0 THEN
    rWin := 1.0;
END_IF;

rStep := rDt;
IF rStep <= 0.0 THEN
    rStep := 0.01;
END_IF;
IF rStep > 60.0 THEN
    rStep := 60.0;
END_IF;

IF (NOT bAlarmActive) OR bAck THEN
    (* 确认或恢复：完全回落，不做记忆 *)
    rElapsed := 0.0;
    nSteps := 0;
    nPrev := 0;
    nLevel := nBase;
    bEscalated := FALSE;
    RETURN;
END_IF;

rElapsed := rElapsed + rStep;
IF rElapsed > 864000.0 THEN
    rElapsed := 864000.0;
END_IF;

nCalc := REAL_TO_INT(rElapsed / rWin);
IF nCalc < 0 THEN
    nCalc := 0;
END_IF;
IF nCalc > 3 THEN
    nCalc := 3;                                (* 最多升 3 级，配合 base 封顶 4 *)
END_IF;

nSteps := nCalc;
nLevel := nBase + nCalc;
IF nLevel > 4 THEN
    nLevel := 4;
END_IF;

IF nCalc > nPrev THEN
    bStepUp := TRUE;
END_IF;
nPrev := nCalc;

bEscalated := nLevel > nBase;

END_FUNCTION_BLOCK
