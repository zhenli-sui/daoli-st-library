(*==============================================================================
 * 组件名称 (Component)  : FB_DL_KnxBusAccessFrameArbitrate
 * 类型 (Type)           : FB（通信：KNX 总线访问优先级与发送退避）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·楼宇总线
 * 功能 (Function)       : KNX 是共享总线，多个设备同时发送会撞车。标准做法是
 *                         监听空闲、按优先级（系统/报警/普通）排队，冲突后随机
 *                         退避重发。本件实现发送队列的优先级出队与冲突退避计时，
 *                         高优先级报文不因低优先级排队而被饿死。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 KNX CSMA/CA 与优先级
 *                         退避机制独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 退避时间为 1~8 个时隙（时隙长度 rSlotMs 可配）。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bBusIdle      : BOOL ｜ 总线空闲
// [IN ] bCollision    : BOOL ｜ 本次发送冲突
// [IN ] nSysQueue     : INT  ｜ 系统优先级待发数
// [IN ] nAlarmQueue   : INT  ｜ 报警优先级待发数
// [IN ] nNormalQueue  : INT  ｜ 普通优先级待发数
// [IN ] rSlotMs       : REAL ｜ 时隙长度（ms，默认 1.0）
// [OUT] bSend         : BOOL ｜ 允许发送
// [OUT] nPriorityOut  : INT  ｜ 0 系统 / 1 报警 / 2 普通
// [OUT] rBackoffMs    : REAL ｜ 当前退避剩余（ms）
// 调用示例 / usage: fbKnx(bBusIdle := bIdle, bCollision := bCol, nSysQueue := 0, nAlarmQueue := 2, nNormalQueue := 9);
// 扫描周期 / scan:   每 10 ms 调用
// 运行环境 / env:   IEC 61131-3 标准 ST；跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_KnxBusAccessFrameArbitrate
VAR_INPUT
    bEnable      : BOOL := TRUE;
    bBusIdle     : BOOL;
    bCollision   : BOOL;
    nSysQueue    : INT;
    nAlarmQueue  : INT;
    nNormalQueue : INT;
    rSlotMs      : REAL := 1.0;
    rDtMs        : REAL := 10.0;
    nSeed        : INT := 12345;
END_VAR
VAR_OUTPUT
    bSend        : BOOL;
    nPriorityOut : INT;
    rBackoffMs   : REAL;
END_VAR
VAR
    nBackoffSlots : INT;
    bPrevColl     : BOOL;
    nRnd          : INT;
END_VAR

bSend := FALSE;

IF NOT bEnable THEN
    RETURN;
END_IF

// 伪随机退避：线性同余，范围 1..8 个时隙
IF bCollision AND (NOT bPrevColl) THEN
    nSeed := (nSeed * 251 + 17) MOD 2048;
    nBackoffSlots := 1 + (nSeed MOD 8);
    rBackoffMs := INT_TO_REAL(nBackoffSlots) * rSlotMs;
END_IF
bPrevColl := bCollision;

IF rBackoffMs > 0.0 THEN
    rBackoffMs := rBackoffMs - rDtMs;
    IF rBackoffMs < 0.0 THEN
        rBackoffMs := 0.0;
    END_IF
    RETURN;                                  // 退避期间不发
END_IF

IF NOT bBusIdle THEN
    RETURN;
END_IF

// 严格优先级出队
IF nSysQueue > 0 THEN
    nPriorityOut := 0;
    bSend := TRUE;
ELSIF nAlarmQueue > 0 THEN
    nPriorityOut := 1;
    bSend := TRUE;
ELSIF nNormalQueue > 0 THEN
    nPriorityOut := 2;
    bSend := TRUE;
END_IF

END_FUNCTION_BLOCK
