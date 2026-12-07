(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusCommEventLogParse
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·Modbus 通信事件
 * 功能 (Function)       :
 *   解析「取通信事件日志」响应（功能码 0x0C），把事件字节流按类别计数。
 *   响应布局：ByteCount(1) Status(2) EventCount(2) MessageCount(2) Event[0..N]
 *   每个事件字节：bit7 = 0 收到 / 1 发出；bit6 = 1 表示进入只听模式；
 *   bit0..3 = 事件码（0x01 非法功能、0x02 非法地址、0x03 非法数据值、
 *   0x04 从站故障、0x05 确认、0x06 从站忙、0x08 存储奇偶错、
 *   0x0A 网关路径不可用、0x0B 网关目标无响应）。
 *   为什么要分类计数而不是只报总数：现场"能通但偶发异常"的场景，异常码的分布
 *   直接指向病根——0x02 扎堆是地址表抄错，0x06 扎堆是轮询周期太短，
 *   0x0A/0x0B 扎堆是网关下游掉站。只给总数等于把诊断信息扔掉。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 应用协议规范
 *                         V1.1b3 第 6.12 节（0x0C Get Comm Event Log）与第 7 章异常码表
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL/BYTE
 * 接口约定 (Contract)   : 只计数，不留原始字节；需要留证时由调用方另存缓冲
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] aPdu   : ARRAY[0..63] OF BYTE ｜ 响应 PDU（含功能码 0x0C）
// [IN ] nLen   : INT ｜ 有效字节数
// [OUT] bValid : BOOL｜ 长度自洽（ByteCount 与实到字节相符）且功能码正确
// [OUT] nEventCount : INT ｜ 从站事件计数器（与 0x0B 同源）
// [OUT] nMsgCount   : INT ｜ 从站收到的报文总数
// [OUT] nLogCnt     : INT ｜ 本帧携带的事件字节个数
// [OUT] nRecvCnt    : INT ｜ 接收类事件个数
// [OUT] nSentCnt    : INT ｜ 发出类事件个数
// [OUT] nExcCnt     : INT ｜ 带异常码的事件个数
// [OUT] nListenOnly : INT ｜ 进入只听模式的事件个数（正常应为 0 或 1）
// [OUT] nAddrErr    : INT ｜ 0x02 非法数据地址次数（地址表错的最强信号）
// [OUT] nBusyErr    : INT ｜ 0x06 从站忙次数（轮询过快的最强信号）
// [OUT] bTruncated  : BOOL｜ 声明字节数大于实到字节，事件被截断
// 计算口径 / formula: 事件区起于下标 8，止于 1 + ByteCount（含 7 字节头）
// 调用示例 / usage:
//   bOk := FC_DL_ModbusCommEventLogParse(aPdu := aRsp, nLen := nL, bValid => bV,
//            nEventCount => nEc, nMsgCount => nMc, nLogCnt => nLg, nRecvCnt => nRc,
//            nSentCnt => nSc, nExcCnt => nXc, nListenOnly => nLo,
//            nAddrErr => nAe, nBusyErr => nBe, bTruncated => bT);
// 扫描周期 / scan:  每次 0x0C 响应后调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusCommEventLogParse : BOOL
VAR_INPUT
    aPdu : ARRAY[0..63] OF BYTE;
    nLen : INT;
END_VAR
VAR_OUTPUT
    bValid     : BOOL;
    nEventCount : INT;
    nMsgCount  : INT;
    nLogCnt    : INT;
    nRecvCnt   : INT;
    nSentCnt   : INT;
    nExcCnt    : INT;
    nListenOnly : INT;
    nAddrErr   : INT;
    nBusyErr   : INT;
    bTruncated : BOOL;
END_VAR
VAR
    nBc   : INT;
    i     : INT;
    nPos  : INT;
    nEv   : INT;
    bSent : BOOL;
    bLis  : BOOL;
    nCode : INT;
    nEnd  : INT;
END_VAR

bValid      := FALSE;
nEventCount := 0;
nMsgCount   := 0;
nLogCnt     := 0;
nRecvCnt    := 0;
nSentCnt    := 0;
nExcCnt     := 0;
nListenOnly := 0;
nAddrErr    := 0;
nBusyErr    := 0;
bTruncated  := FALSE;

// 段 1｜最小长度 8 字节（FC + ByteCount + Status2 + EventCount2 + MsgCount2 = 8 含头）
IF nLen < 8 THEN
    FC_DL_ModbusCommEventLogParse := FALSE;
    RETURN;
END_IF;
IF BYTE_TO_INT(aPdu[0]) <> 12 THEN
    FC_DL_ModbusCommEventLogParse := FALSE;
    RETURN;
END_IF;

nBc := BYTE_TO_INT(aPdu[1]);
nEventCount := BYTE_TO_INT(aPdu[4]) * 256 + BYTE_TO_INT(aPdu[5]);
nMsgCount   := BYTE_TO_INT(aPdu[6]) * 256 + BYTE_TO_INT(aPdu[7]);

// 段 2｜事件区边界：声明总长 = 1 + nBc；实到少于声明即截断，多于声明说明切帧错位
nEnd := 1 + nBc;
IF nEnd > nLen THEN
    bTruncated := TRUE;
    nEnd := nLen;
END_IF;
IF nEnd > 64 THEN
    nEnd := 64;                        // 缓冲硬上限，防止越界读
END_IF;

// 段 3｜逐事件分类
nPos := 8;
FOR i := 0 TO 55 DO
    IF nPos >= nEnd THEN
        EXIT;
    END_IF;
    nEv  := BYTE_TO_INT(aPdu[nPos]);
    bSent := FALSE;
    bLis  := FALSE;
    IF nEv >= 128 THEN
        bSent := TRUE;
        nEv := nEv - 128;
    END_IF;
    IF nEv >= 64 THEN
        bLis := TRUE;
        nEv := nEv - 64;
    END_IF;
    nCode := nEv;
    nLogCnt := nLogCnt + 1;
    IF bSent THEN
        nSentCnt := nSentCnt + 1;
    ELSE
        nRecvCnt := nRecvCnt + 1;
    END_IF;
    IF bLis THEN
        nListenOnly := nListenOnly + 1;
    END_IF;
    IF (nCode >= 1) AND (nCode <= 11) THEN
        nExcCnt := nExcCnt + 1;
        IF nCode = 2 THEN
            nAddrErr := nAddrErr + 1;
        END_IF;
        IF nCode = 6 THEN
            nBusyErr := nBusyErr + 1;
        END_IF;
    END_IF;
    nPos := nPos + 1;
END_FOR;

// 段 4｜自洽判定：ByteCount 必须等于 6（头内固定字段）+ 事件个数
bValid := (nBc = 6 + nLogCnt) AND (nLen >= 8);
FC_DL_ModbusCommEventLogParse := bValid;
END_FUNCTION
