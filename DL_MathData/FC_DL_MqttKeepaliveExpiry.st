(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttKeepaliveExpiry
 * 类型 (Type)           : FC（MQTT 心跳超时判定与发送窗口计算）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 按 3.1.1 规定，服务端在 1.5 倍 Keep Alive 内未收到任何控制
 *                         报文即判链路死亡；本件给出三个可用量：是否已超时、距超时
 *                         剩余秒数、以及客户端侧「何时该发 PINGREQ」。Keep Alive=0
 *                         表示关闭心跳（不得据此判死链路，否则长连接会被误杀）。
 *                         现场价值：无线/4G 链路偶发 30 s 静默很常见，把 1.5 倍判据
 *                         和客户端发送窗口分开算，才能既不误断链、又不留死连接。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OASIS MQTT Version 3.1.1
 *                         §3.1.2.10（Keep Alive 语义：1.5 倍未收到报文即断开，
 *                         0 表示关闭）独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         以秒为单位的实数计时，不依赖系统时钟。
 * 接口约定 (Contract)   : rElapsedSec 由调用方用 rDt 累加得到，收到任何报文即清零；
 *                         bDisabled=TRUE 时 bExpired 恒 FALSE。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rKeepAliveSec : REAL ｜ 协商的 Keep Alive（秒），0 = 关闭心跳
// [IN   ] rElapsedSec   : REAL ｜ 距上次收到对端报文已过秒数
// [IN   ] rMarginSec    : REAL ｜ 客户端提前量（秒），用于算 PINGREQ 发送点
// [OUT  ] bExpired      : BOOL ｜ 已超过 1.5 倍 Keep Alive（应判链路死亡）
// [OUT  ] bDisabled     : BOOL ｜ Keep Alive = 0，心跳关闭
// [OUT  ] rDeadlineSec  : REAL ｜ 超时阈值（1.5 × Keep Alive）
// [OUT  ] rRemainSec    : REAL ｜ 距超时还剩秒数（已超时为 0）
// [OUT  ] bPingDue      : BOOL ｜ 客户端应发 PINGREQ（已过 Keep Alive − 提前量）
// [OUT  ] bNegParam     : BOOL ｜ 入参非法（负数或提前量 ≥ Keep Alive）
// 计算口径 / formula: rDeadline = 1.5·KA；rRemain = rDeadline − elapsed；PINGREQ 点 = KA − margin
// 调用示例 / usage: FC_DL_MqttKeepaliveExpiry(rKeepAliveSec := 60.0, rElapsedSec := rIdle,
//   rMarginSec := 5.0, bExpired => bDead, bDisabled => bOff, rDeadlineSec => rDl,
//   rRemainSec => rRem, bPingDue => bPing, bNegParam => bNeg);
//   IF bDead THEN 断链重连 ELSIF bPing THEN 发 PINGREQ END_IF
// 扫描周期 / scan:    每周期调用（建议 100~500 ms 任务），与 rIdle 累加同一任务内使用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MqttKeepaliveExpiry : INT
VAR_INPUT
    rKeepAliveSec : REAL;
    rElapsedSec   : REAL;
    rMarginSec    : REAL;
END_VAR
VAR_OUTPUT
    bExpired     : BOOL;
    bDisabled    : BOOL;
    rDeadlineSec : REAL;
    rRemainSec   : REAL;
    bPingDue     : BOOL;
    bNegParam    : BOOL;
END_VAR

FC_DL_MqttKeepaliveExpiry := 0;
bExpired := FALSE;
bDisabled := FALSE;
rDeadlineSec := 0.0;
rRemainSec := 0.0;
bPingDue := FALSE;
bNegParam := FALSE;

IF (rKeepAliveSec < 0.0) OR (rElapsedSec < 0.0) OR (rMarginSec < 0.0) THEN
    bNegParam := TRUE;
    FC_DL_MqttKeepaliveExpiry := -1;
    RETURN;
END_IF;

IF rKeepAliveSec <= 0.0 THEN
    bDisabled := TRUE;
    RETURN;                                    (* 心跳关闭：不得据此判死链路 *)
END_IF;

IF rMarginSec >= rKeepAliveSec THEN
    bNegParam := TRUE;
    FC_DL_MqttKeepaliveExpiry := -1;
    RETURN;
END_IF;

rDeadlineSec := rKeepAliveSec * 1.5;
rRemainSec := rDeadlineSec - rElapsedSec;

IF rRemainSec < 0.0 THEN
    rRemainSec := 0.0;
END_IF;

IF rElapsedSec >= rDeadlineSec THEN
    bExpired := TRUE;
END_IF;

IF rElapsedSec >= (rKeepAliveSec - rMarginSec) THEN
    bPingDue := TRUE;
END_IF;

FC_DL_MqttKeepaliveExpiry := 1;
END_FUNCTION
