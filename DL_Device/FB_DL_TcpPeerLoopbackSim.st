(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TcpPeerLoopbackSim
 * 类型 (Type)           : FB（仿真：TCP 对端回环，含延迟、丢包、重复应答）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·通信对端
 * 功能 (Function)       : 在纯逻辑层模拟一个"不太可靠"的对端：请求进来后延迟
 *                         nDelayCycles 个周期才回，按 nDropEvery 的整数倍丢弃，
 *                         按 nDupEvery 的整数倍重复回两次。用途是把上位软件的
 *                         重连、幂等、去重逻辑逼出来——真实网络里这三件事都会发生，
 *                         而实验室里直连交换机时几乎永远复现不了。
 *                         本件不涉及 socket、不占端口，只处理"请求—延迟—应答"语义。
 *                         丢弃的请求不是"迟到的应答"，而是永不应答，调用方必须靠
 *                         自己的超时重发，这正是要验证的行为。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TCP 传输语义（不乱序、
 *                         可能丢包与重复）与工业网关联调经验独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : bReq 为电平，上升沿受理；bBusy 期间忽略新请求；
 *                         丢弃时 bDropped 单周期置位，调用方据此核对重传次数；
 *                         重复帧在 bResp 上以 bDuplicate=TRUE 出现，载荷相同。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable      : BOOL ｜ 使能
// [IN   ] bReq         : BOOL ｜ 请求到达（电平，上升沿受理）
// [IN   ] nDelayCycles : INT  ｜ 应答延迟（周期数，0..100，超界钳位）
// [IN   ] nDropEvery   : INT  ｜ 每第 N 个请求丢弃（0 不丢）
// [IN   ] nDupEvery    : INT  ｜ 每第 N 个请求重复应答（0 不重复）
// [IN   ] nPayload     : INT  ｜ 请求负载（原样回显，便于核对配对）
// [OUT  ] bResp        : BOOL ｜ 应答脉冲（单周期）
// [OUT  ] nRespPayload : INT  ｜ 回显负载
// [OUT  ] bDropped     : BOOL ｜ 本次请求被丢弃（单周期）
// [OUT  ] bDuplicate   : BOOL ｜ 本次应答为重复帧（单周期）
// [OUT  ] nAccepted    : DINT ｜ 受理请求累计
// [OUT  ] nDropTotal   : DINT ｜ 丢弃累计
// [OUT  ] bBusy        : BOOL ｜ 等待应答中
// 调用示例 / usage:
//   fbPeer(bEnable := TRUE, bReq := bSend, nDelayCycles := 3, nDropEvery := 7,
//          nDupEvery := 11, nPayload := nSeq);
//   IF fbPeer.bResp THEN nEcho := fbPeer.nRespPayload; END_IF
// 扫描周期 / scan:   每周期调用；延迟按周期计数，任务周期变化时须同步 nDelayCycles
// 运行环境 / env:   IEC 61131-3 标准 ST，无 socket 依赖，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_TcpPeerLoopbackSim
VAR_INPUT
    bEnable      : BOOL;
    bReq         : BOOL;
    nDelayCycles : INT := 0;
    nDropEvery   : INT := 0;
    nDupEvery    : INT := 0;
    nPayload     : INT;
END_VAR
VAR_OUTPUT
    bResp        : BOOL;
    nRespPayload : INT;
    bDropped     : BOOL;
    bDuplicate   : BOOL;
    nAccepted    : DINT;
    nDropTotal   : DINT;
    bBusy        : BOOL;
END_VAR
VAR
    bPrevReq : BOOL;
    bPending : BOOL;
    bEmitDup : BOOL;
    nDupLeft : INT;
    nWait    : INT;
    nSeq     : DINT;
    nHeld    : INT;
END_VAR

bResp := FALSE;
bDropped := FALSE;
bDuplicate := FALSE;

// 延迟参数钳位：负值视为 0，过大值收敛到 100 周期，避免调用方误配后长时间挂死
IF nDelayCycles < 0 THEN
    nDelayCycles := 0;
ELSIF nDelayCycles > 100 THEN
    nDelayCycles := 100;
END_IF

IF NOT bEnable THEN
    bBusy := FALSE;
    bPending := FALSE;
    bEmitDup := FALSE;
    nDupLeft := 0;
    bPrevReq := bReq;
    RETURN;
END_IF

// 1) 上升沿受理：计数、装载、按策略决定丢弃或重复
IF bReq AND NOT bPrevReq AND NOT bPending THEN
    nSeq := nSeq + 1;
    nHeld := nPayload;
    nWait := nDelayCycles;
    nAccepted := nAccepted + 1;
    IF (nDropEvery > 0) AND ((nSeq MOD INT_TO_DINT(nDropEvery)) = 0) THEN
        bDropped := TRUE;
        nDropTotal := nDropTotal + 1;
        bPending := FALSE;
        nDupLeft := 0;
        bEmitDup := FALSE;                     // 永不应答
    ELSE
        bPending := TRUE;
        IF (nDupEvery > 0) AND ((nSeq MOD INT_TO_DINT(nDupEvery)) = 0) THEN
            nDupLeft := 1;
        ELSE
            nDupLeft := 0;
        END_IF
    END_IF
END_IF
bPrevReq := bReq;

// 2) 延迟倒计时与出帧：重复帧在本帧之后再补一帧同载荷
IF bPending THEN
    bBusy := TRUE;
    IF nWait > 0 THEN
        nWait := nWait - 1;
    ELSIF nDupLeft > 0 THEN
        bResp := TRUE;
        bDuplicate := bEmitDup;
        nRespPayload := nHeld;
        nDupLeft := nDupLeft - 1;
        bEmitDup := TRUE;
    ELSE
        bResp := TRUE;
        bDuplicate := bEmitDup;
        nRespPayload := nHeld;
        bPending := FALSE;
        bEmitDup := FALSE;
        bBusy := FALSE;
    END_IF
ELSE
    bBusy := FALSE;
END_IF

END_FUNCTION_BLOCK
