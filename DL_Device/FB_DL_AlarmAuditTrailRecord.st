(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmAuditTrailRecord
 * 类型 (Type)           : FB（报警操作审计环形记录）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 报警「人为动作」审计流水。事故复盘时最常被问的一句是
 *                         「这个报警是谁屏蔽的、什么时候屏蔽的」。只把报警状态存进
 *                         趋势是不够的——状态看不出动作。本件把确认/搁置/屏蔽三类
 *                         动作按发生顺序写入定长环形缓冲，记录动作码、报警号与时间戳，
 *                         供上位机定期取走落库。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62682 §9 关于报警系统操作
 *                         可审计（audit trail）的要求、21 CFR Part 11 关于电子记录
 *                         不可静默覆盖的思路独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         定长缓冲，无动态内存，掉电重启后内容清零（需持久化请上层转存）。
 * 接口约定 (Contract)   : 三类动作各取上升沿，同一周期多个动作时按「确认 → 搁置 → 屏蔽」
 *                         顺序各记一条。缓冲 8 条，nHead 为下一次写入位置；nWritten
 *                         累计写入总数（饱和 32000），用于判断是否已覆盖旧记录。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL ｜ 使能
// [IN   ] bAckEvt     : BOOL ｜ 确认动作（上升沿）
// [IN   ] bShelveEvt  : BOOL ｜ 搁置动作（上升沿）
// [IN   ] bSuppressEvt: BOOL ｜ 屏蔽动作（上升沿）
// [IN   ] nAlarmId    : INT ｜ 报警编号
// [IN   ] rNowSec     : REAL ｜ 当前时间（秒，调用方给，避免依赖 RTC）
// [OUT  ] anLogId     : ARRAY[0..7] OF INT ｜ 环形缓冲：报警号
// [OUT  ] anLogAct    : ARRAY[0..7] OF INT ｜ 环形缓冲：动作码 1 确认 / 2 搁置 / 3 屏蔽
// [OUT  ] arLogTime   : ARRAY[0..7] OF REAL ｜ 环形缓冲：发生时刻
// [OUT  ] nHead       : INT ｜ 下次写入位置 0..7
// [OUT  ] nWritten    : INT ｜ 累计写入条数（饱和）
// [OUT  ] bNewEntry   : BOOL ｜ 本周期有新记录（供上位机立即取走）
// 计算口径 / formula: 每条动作写一格并 nHead := (nHead+1) MOD 8；nWritten 独立累加
// 调用示例 / usage: fbAu(bEn := TRUE, bAckEvt := bAckPulse, bShelveEvt := bShPulse,
//   bSuppressEvt := bSpPulse, nAlarmId := nCurAlm, rNowSec := rClockSec);
//   IF fbAu.bNewEntry THEN 取 (nHead+7) MOD 8 格上传 END_IF
// 扫描周期 / scan:   每周期调用；动作必须由调用方给出单周期脉冲
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmAuditTrailRecord
VAR_INPUT
    bEn          : BOOL;
    bAckEvt      : BOOL;
    bShelveEvt   : BOOL;
    bSuppressEvt : BOOL;
    nAlarmId     : INT;
    rNowSec      : REAL;
END_VAR
VAR_OUTPUT
    anLogId   : ARRAY[0..7] OF INT;
    anLogAct  : ARRAY[0..7] OF INT;
    arLogTime : ARRAY[0..7] OF REAL;
    nHead     : INT;
    nWritten  : INT;
    bNewEntry : BOOL;
END_VAR
VAR
    i          : INT;
    bFirst     : BOOL;
    bPrevAck   : BOOL;
    bPrevSh    : BOOL;
    bPrevSp    : BOOL;
    nAct       : INT;
    bDo        : BOOL;
END_VAR

IF NOT bFirst THEN
    bFirst := TRUE;
    bPrevAck := bAckEvt;
    bPrevSh := bShelveEvt;
    bPrevSp := bSuppressEvt;
    nHead := 0;
    nWritten := 0;
    FOR i := 0 TO 7 DO
        anLogId[i] := 0;
        anLogAct[i] := 0;
        arLogTime[i] := 0.0;
    END_FOR;
END_IF;

bNewEntry := FALSE;

IF NOT bEn THEN
    bPrevAck := bAckEvt;
    bPrevSh := bShelveEvt;
    bPrevSp := bSuppressEvt;
    RETURN;
END_IF;

(* 同一周期多动作：依次写入，保证顺序可读 *)
FOR i := 1 TO 3 DO
    nAct := 0;
    IF i = 1 THEN
        IF bAckEvt AND NOT bPrevAck THEN
            nAct := 1;
        END_IF;
    ELSIF i = 2 THEN
        IF bShelveEvt AND NOT bPrevSh THEN
            nAct := 2;
        END_IF;
    ELSE
        IF bSuppressEvt AND NOT bPrevSp THEN
            nAct := 3;
        END_IF;
    END_IF;

    IF nAct > 0 THEN
        anLogId[nHead] := nAlarmId;
        anLogAct[nHead] := nAct;
        arLogTime[nHead] := rNowSec;
        nHead := nHead + 1;
        IF nHead > 7 THEN
            nHead := 0;
        END_IF;
        IF nWritten < 32000 THEN
            nWritten := nWritten + 1;
        END_IF;
        bNewEntry := TRUE;
    END_IF;
END_FOR;

bPrevAck := bAckEvt;
bPrevSh := bShelveEvt;
bPrevSp := bSuppressEvt;

END_FUNCTION_BLOCK
