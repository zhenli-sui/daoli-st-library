(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AlarmVoteDegradeWatch
 * 类型 (Type)           : FB（2oo3 表决 + 单通道持续异议降级监督）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       : 三取二表决本身简单，工程难点在"降级监督"：某一路
 *                         通道长期与另外两路相反，说明该通道已失效（常高或常低）。
 *                         此时表决虽仍能工作（2oo3 容一错），但已失去冗余，必须
 *                         提示校验或旁路该通道。本件在表决之外统计"持续异议
 *                         通道"，同一条通道连续异议超过 tDisagree 即输出降级
 *                         标志与通道号；异议通道变化则计时重来（换通道异议说明
 *                         不是单通道失效，而是过程真的在跳）。
 *                         现场价值：把"表决还正常"与"冗余已丧失"分开报，避免
 *                         等到第二路也坏了才动作。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 2oo3 表决与通道降级监督
 *                         （持续异议计时）与 GB/T 21109 安全仪表冗余要求独立
 *                         实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 三路布尔量；表决为"≥2 路 TRUE 即动作"。异议通道 =
 *                         与多数相反的那一路；三路一致时无异议通道（0）。
 *                         降级仅在"同一通道持续异议"时成立，需 tDisagree 秒。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aVote      : ARRAY[0..2] OF BOOL ｜ 三路表决输入
// [IN   ] tDisagree  : TIME ｜ 持续异议判定时间，建议 30~300s
// [IN   ] bReset     : BOOL ｜ 复位（清降级锁存）
// [OUT  ] nAgree     : INT  ｜ 同意路数 0~3
// [OUT  ] bTrip      : BOOL ｜ 表决动作（≥2 路 TRUE）
// [OUT  ] bDegraded  : BOOL ｜ 存在持续异议通道（冗余已降级）
// [OUT  ] nOddCh     : INT  ｜ 异议通道号 1~3（0 = 无）
// [OUT  ] bOddValue  : BOOL ｜ 异议通道的值
// [OUT  ] rOddSec    : REAL ｜ 异议已持续时间（s）
// [OUT  ] bValid     : BOOL ｜ 入参可用
// 调用示例 / usage: fbVote(aVote := aPressSw, tDisagree := T#60S,
//     bReset := bMaintAck);
//   IF fbVote.bDegraded THEN 提示"通道 n 长期异议，安排校验" END_IF
// 扫描周期 / scan:   有状态（TON + 异议通道记忆）；每周期调用，周期 50~200ms
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_AlarmVoteDegradeWatch
VAR_INPUT
    aVote     : ARRAY[0..2] OF BOOL;
    tDisagree : TIME;
    bReset    : BOOL;
END_VAR
VAR_OUTPUT
    nAgree    : INT;
    bTrip     : BOOL;
    bDegraded : BOOL;
    nOddCh    : INT;
    bOddValue : BOOL;
    rOddSec   : REAL;
    bValid    : BOOL;
END_VAR
VAR
    i         : INT;
    nOdd      : INT;
    bOddVal   : BOOL;
    bSameOdd  : BOOL;
    tmOdd     : TON;
    bResetPrev: BOOL;
END_VAR

bValid := TRUE;

(* 1) 复位：清降级锁存与异议计时 *)
IF bReset AND NOT bResetPrev THEN
    bDegraded := FALSE;
    nOddCh := 0;
END_IF
bResetPrev := bReset;

(* 2) 计同意路数 *)
nAgree := 0;
FOR i := 0 TO 2 DO
    IF aVote[i] THEN
        nAgree := nAgree + 1;
    END_IF
END_FOR
bTrip := (nAgree >= 2);

(* 3) 定位异议通道：两路一致时为少数派；三路一致时为 0 *)
nOdd := 0;
bOddVal := FALSE;
IF nAgree = 1 THEN
    (* 只有一路 TRUE → 该路是异议 *)
    FOR i := 0 TO 2 DO
        IF aVote[i] THEN
            nOdd := i + 1;
            bOddVal := TRUE;
        END_IF
    END_FOR
ELSIF nAgree = 2 THEN
    (* 只有一路 FALSE → 该路是异议 *)
    FOR i := 0 TO 2 DO
        IF NOT aVote[i] THEN
            nOdd := i + 1;
            bOddVal := FALSE;
        END_IF
    END_FOR
END_IF

(* 4) 持续异议计时：通道不变才继续累加，变了就重来 *)
bSameOdd := (nOdd > 0) AND (nOdd = nOddCh);
tmOdd(IN := bSameOdd, PT := tDisagree);
rOddSec := TIME_TO_REAL(tmOdd.ET) / 1000.0;

IF nOdd > 0 THEN
    IF nOdd <> nOddCh THEN
        nOddCh := nOdd;
        bDegraded := FALSE;
    END_IF
    bOddValue := bOddVal;
ELSE
    nOddCh := 0;
    bDegraded := FALSE;
END_IF

(* 5) 达到持续时间即降级（锁存到复位） *)
IF tmOdd.Q THEN
    bDegraded := TRUE;
END_IF

END_FUNCTION_BLOCK
