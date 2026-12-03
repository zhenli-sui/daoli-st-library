(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MqttQos1Retransmit
 * 类型 (Type)           : FB（QoS1 发布未确认重传状态机）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : QoS1 语义是「至少一次」：发出 PUBLISH 后未收到 PUBACK 必须
 *                         带 DUP=1 重发，且重发次数要有上限，否则弱网下会把一条
 *                         报文灌成几十次。本件管理「首发—等待—重发—判失败」全周期，
 *                         并把每次重发标记出来供组帧侧置 DUP 位。
 *                         现场价值：没有重传上限的客户端在 4G 长弱网里会自激，
 *                         一条报警 3 分钟刷 200 次，上端还以为是设备在反复报警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OASIS MQTT Version 3.1.1
 *                         §4.4（QoS1 重发须置 DUP=1，接收方按 PacketId 去重）、
 *                         §3.3.1.1（DUP 标志含义）独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         用 rDt 秒积分代替 TON，便于离线仿真与确定性复测。
 * 接口约定 (Contract)   : bSendReq 取上升沿触发一次新发布；等待期间再给上升沿即放弃
 *                         旧条目重新开始（PacketId 由上层换新）。rDt 必须每周期刷新。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn         : BOOL ｜ 使能；FALSE 时状态复位
// [IN   ] bSendReq    : BOOL ｜ 请求发布（上升沿）
// [IN   ] bAckRecv    : BOOL ｜ 收到对应 PacketId 的 PUBACK
// [IN   ] rDt         : REAL ｜ 扫描间隔（秒），必须 >0
// [IN   ] rTimeoutSec : REAL ｜ 单次等待 ACK 的超时（秒）
// [IN   ] nMaxRetry   : INT ｜ 最大重发次数（0 = 不重发，超时即失败）
// [OUT  ] bSent       : BOOL ｜ 本周期需要组帧发送（单周期脉冲）
// [OUT  ] bDup        : BOOL ｜ 本次发送是否带 DUP=1
// [OUT  ] bFailed     : BOOL ｜ 重发耗尽，判定失败（保持到下次 bSendReq 或复位）
// [OUT  ] nRetry      : INT ｜ 已重发次数
// [OUT  ] rElapsed    : REAL ｜ 本轮已等待秒数
// [OUT  ] nState      : INT ｜ 0 空闲 / 1 等待 ACK / 2 失败
// 计算口径 / formula: 等待超时 rElapsed ≥ rTimeoutSec 则重发；nRetry 达上限转失败
// 调用示例 / usage: fbTx(bEn := TRUE, bSendReq := bPubTrig, bAckRecv := bPubAck,
//   rDt := rScanDt, rTimeoutSec := 5.0, nMaxRetry := 3);
//   IF fbTx.bSent THEN 组 PUBLISH 帧（DUP := fbTx.bDup）并发出 END_IF
// 扫描周期 / scan:    每周期调用；须与网络收发同一任务，rDt 与任务周期一致
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MqttQos1Retransmit
VAR_INPUT
    bEn         : BOOL;
    bSendReq    : BOOL;
    bAckRecv    : BOOL;
    rDt         : REAL;
    rTimeoutSec : REAL;
    nMaxRetry   : INT;
END_VAR
VAR_OUTPUT
    bSent    : BOOL;
    bDup     : BOOL;
    bFailed  : BOOL;
    nRetry   : INT;
    rElapsed : REAL;
    nState   : INT;
END_VAR
VAR
    bPrevReq : BOOL;
    bFirst   : BOOL;
    rStep    : REAL;
    nMaxR    : INT;
END_VAR

IF NOT bFirst THEN
    bSent := FALSE;
    bDup := FALSE;
    bFailed := FALSE;
    nRetry := 0;
    rElapsed := 0.0;
    nState := 0;
    bPrevReq := FALSE;
    bFirst := TRUE;
END_IF;

(* 输入合法性：rDt 非正时按 0 处理，避免计时倒退 *)
rStep := rDt;
IF rStep < 0.0 THEN
    rStep := 0.0;
END_IF;
nMaxR := nMaxRetry;
IF nMaxR < 0 THEN
    nMaxR := 0;
END_IF;

bSent := FALSE;
bDup := FALSE;

IF NOT bEn THEN
    nState := 0;
    nRetry := 0;
    rElapsed := 0.0;
    bFailed := FALSE;
    bPrevReq := bSendReq;
    RETURN;
END_IF;

(* 新发布请求：无论当前处于等待还是失败，一律重新开始 *)
IF bSendReq AND NOT bPrevReq THEN
    nState := 1;
    nRetry := 0;
    rElapsed := 0.0;
    bFailed := FALSE;
    bSent := TRUE;                             (* 首发，DUP=0 *)
    bPrevReq := bSendReq;
    RETURN;
END_IF;
bPrevReq := bSendReq;

IF nState = 1 THEN
    IF bAckRecv THEN
        nState := 0;
        rElapsed := 0.0;
        RETURN;
    END_IF;

    rElapsed := rElapsed + rStep;

    IF rElapsed >= rTimeoutSec THEN
        IF nRetry < nMaxR THEN
            nRetry := nRetry + 1;
            rElapsed := 0.0;
            bSent := TRUE;
            bDup := TRUE;                      (* 重发必须置 DUP=1 *)
        ELSE
            nState := 2;
            bFailed := TRUE;
        END_IF;
    END_IF;
END_IF;

END_FUNCTION_BLOCK
