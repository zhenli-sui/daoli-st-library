(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmSilenceMgr
 * 类型 (Type)           : FB（消音管理：消音≠确认，新报警破静音）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       : 现场"静音"按钮常被做成"永久关喇叭"，结果高优先级
 *                         报警来了也不响，等于拆掉了听觉通道。正确语义是：
 *                         静音只压住当前这批报警的声光，且有最长静音时限；
 *                         一旦出现"更高优先级"或"静音之后新发生"的报警，必须
 *                         立即破静音重新发声。本件同时输出"静音剩余时间"与
 *                         "破静音原因"，便于追责与自检。
 *                         现场价值：既让操作员能止噪，又不牺牲报警可听性。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-18.2 消音（silence）
 *                         与确认（acknowledge）分离原则独立实现；未复制任何
 *                         源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 优先级 0=无 1=低 2=中 3=高。静音在"有活动报警"时
 *                         才生效；静音期间出现更高优先级或新增报警即破除。
 *                         最长静音时间到达后自动恢复发声（不锁存）。
 *                         bHornOn = 有活动报警 且 未被静音 且 未确认过全部。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nActivePrio : INT  ｜ 当前最高活动报警优先级（0~3）
// [IN   ] nActiveCnt  : INT  ｜ 当前活动报警条数
// [IN   ] bSilenceBtn : BOOL ｜ 静音按钮（上升沿）
// [IN   ] tSilenceMax : TIME ｜ 最长静音时间，建议 60~300s
// [IN   ] bAckAll     : BOOL ｜ 全部已确认（已确认且条件消失）
// [OUT  ] bHornOn     : BOOL ｜ 应发声
// [OUT  ] bSilenced   : BOOL ｜ 处于静音状态
// [OUT  ] rSilenceLeftSec : REAL ｜ 静音剩余时间（s）
// [OUT  ] nBreakReason: INT  ｜ 破静音原因 1=更高优先级 2=新增报警 3=超时 0=无
// [OUT  ] bValid      : BOOL ｜ 入参可用
// 调用示例 / usage: fbSil(nActivePrio := nMaxPrio, nActiveCnt := nAlarmCnt,
//     bSilenceBtn := bSilBtn, tSilenceMax := T#120S, bAckAll := bAllAcked);
//   bHorn := fbSil.bHornOn;
// 扫描周期 / scan:   有状态（TON + 静音期快照）；每周期调用，周期 100~500ms
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmSilenceMgr
VAR_INPUT
    nActivePrio : INT;
    nActiveCnt  : INT;
    bSilenceBtn : BOOL;
    tSilenceMax : TIME;
    bAckAll     : BOOL;
END_VAR
VAR_OUTPUT
    bHornOn       : BOOL;
    bSilenced     : BOOL;
    rSilenceLeftSec : REAL;
    nBreakReason  : INT;
    bValid        : BOOL;
END_VAR
VAR
    tmSil    : TON;
    bBtnPrev : BOOL;
    nPrioAtSil : INT;
    nCntAtSil  : INT;
END_VAR

bValid := (nActivePrio >= 0) AND (nActivePrio <= 3) AND (nActiveCnt >= 0)
          AND (tSilenceMax > T#0S);

(* 1) 静音按钮：仅在存在活动报警时生效，并记录当时的优先级与条数 *)
IF bSilenceBtn AND NOT bBtnPrev AND bValid THEN
    IF (nActiveCnt > 0) AND NOT bSilenced THEN
        bSilenced := TRUE;
        nPrioAtSil := nActivePrio;
        nCntAtSil := nActiveCnt;
        nBreakReason := 0;
    END_IF
END_IF
bBtnPrev := bSilenceBtn;

(* 2) 破静音判据：更高优先级 / 新增报警 / 超时 *)
IF bSilenced THEN
    IF nActivePrio > nPrioAtSil THEN
        bSilenced := FALSE;
        nBreakReason := 1;
    ELSIF nActiveCnt > nCntAtSil THEN
        bSilenced := FALSE;
        nBreakReason := 2;
    END_IF
END_IF

(* 3) 静音计时：静音期间计时，到达上限自动恢复 *)
tmSil(IN := bSilenced, PT := tSilenceMax);
IF tmSil.Q THEN
    bSilenced := FALSE;
    nBreakReason := 3;
END_IF
IF bSilenced THEN
    rSilenceLeftSec := TIME_TO_REAL(tSilenceMax - tmSil.ET) / 1000.0;
    IF rSilenceLeftSec < 0.0 THEN
        rSilenceLeftSec := 0.0;
    END_IF
ELSE
    rSilenceLeftSec := 0.0;
END_IF

(* 4) 发声判据：有活动报警、未静音、且未全部确认 *)
bHornOn := (nActiveCnt > 0) AND (NOT bSilenced) AND (NOT bAckAll);

(* 5) 无活动报警时静音自动失效，避免"静音残留" *)
IF nActiveCnt <= 0 THEN
    bSilenced := FALSE;
    nBreakReason := 0;
END_IF

END_FUNCTION_BLOCK
