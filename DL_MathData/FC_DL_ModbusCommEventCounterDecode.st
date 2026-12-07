(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusCommEventCounterDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·Modbus 通信事件
 * 功能 (Function)       :
 *   解读「取通信事件计数器」响应（功能码 0x0B）并做增量判定。
 *   响应只有 4 字节：Status(2) + EventCount(2)。Status=0xFFFF 表示从站尚在处理
 *   上一条请求（忙碌），此时 EventCount 不可信；Status=0x0000 才有效。
 *   工程要点：EventCount 是 16 位自由回绕计数器，溢出后从 65535 回到 0，
 *   直接做 nNow - nPrev 会得到巨大负数，把"没事件"误判成"事件洪水"。
 *   本件按模 65536 求增量，并单独标记 bWrapped，使趋势图不会出现锯齿尖峰。
 *   为什么值得用：0x0B 是唯一不读寄存器就能拿到"从站到底收到几条报文"的标准手段，
 *   用它可以在不干扰工艺数据的情况下判断链路是否真的在通（寄存器全 0 也可能是真值）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 应用协议规范
 *                         V1.1b3 第 6.11 节（0x0B Get Comm Event Counter）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL/BYTE
 * 接口约定 (Contract)   : 只解读单帧，不比时间窗；调用方自行按扫描周期累计速率
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] aPdu    : ARRAY[0..7] OF BYTE ｜ 响应 PDU（含功能码 0x0B）
// [IN ] nLen    : INT ｜ 有效字节数（正常为 5）
// [IN ] nPrev   : INT ｜ 上次有效事件计数（首次调用传 -1 表示无基准）
// [OUT] bBusy   : BOOL｜ Status=0xFFFF，从站忙，本帧计数无效
// [OUT] nCount  : INT ｜ 本次事件计数 0..65535
// [OUT] nDelta  : INT ｜ 相对上次的增量（无基准时为 0）
// [OUT] bWrapped: BOOL｜ 发生 16 位回绕（本次 < 上次）
// [OUT] bAdvanced : BOOL｜ 确有新事件（增量 > 0）
// [OUT] bValid  : BOOL｜ 帧长与功能码正确且非忙
// 计算口径 / formula: nDelta = nCount - nPrev；若 < 0 则 nDelta += 65536 并置 bWrapped
// 调用示例 / usage:
//   bOk := FC_DL_ModbusCommEventCounterDecode(aPdu := aRsp, nLen := nL,
//            nPrev := nLastCnt, bBusy => bB, nCount => nC, nDelta => nD,
//            bWrapped => bW, bAdvanced => bA, bValid => bV);
//   IF bV AND bA THEN nLastCnt := nC; END_IF
// 扫描周期 / scan:  每次 0x0B 响应后调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusCommEventCounterDecode : BOOL
VAR_INPUT
    aPdu  : ARRAY[0..7] OF BYTE;
    nLen  : INT;
    nPrev : INT;
END_VAR
VAR_OUTPUT
    bBusy     : BOOL;
    nCount    : INT;
    nDelta    : INT;
    bWrapped  : BOOL;
    bAdvanced : BOOL;
    bValid    : BOOL;
END_VAR
VAR
    nStatus : INT;
    nNow    : INT;
END_VAR

bBusy     := FALSE;
nCount    := 0;
nDelta    := 0;
bWrapped  := FALSE;
bAdvanced := FALSE;
bValid    := FALSE;

// 段 1｜长度与功能码：正常响应 5 字节（FC + Status2 + Count2）
IF nLen < 5 THEN
    FC_DL_ModbusCommEventCounterDecode := FALSE;
    RETURN;
END_IF;
IF BYTE_TO_INT(aPdu[0]) <> 11 THEN
    FC_DL_ModbusCommEventCounterDecode := FALSE;
    RETURN;
END_IF;

// 段 2｜大端取 Status 与 Count
nStatus := BYTE_TO_INT(aPdu[1]) * 256 + BYTE_TO_INT(aPdu[2]);
nNow    := BYTE_TO_INT(aPdu[3]) * 256 + BYTE_TO_INT(aPdu[4]);

// 段 3｜忙判定：规范只定义 0x0000 与 0xFFFF 两种，其余值按"异常但可用"处理并保留原值
IF nStatus = 65535 THEN
    bBusy := TRUE;
    bValid := FALSE;
    FC_DL_ModbusCommEventCounterDecode := FALSE;
    RETURN;
END_IF;

nCount := nNow;
bValid := TRUE;

// 段 4｜增量：按 16 位模求差，负数即回绕（不要用绝对值，会把回绕方向搞反）
IF nPrev >= 0 THEN
    IF nNow >= nPrev THEN
        nDelta := nNow - nPrev;
    ELSE
        nDelta := (nNow + 65536) - nPrev;
        bWrapped := TRUE;
    END_IF;
    bAdvanced := (nDelta > 0);
END_IF;

FC_DL_ModbusCommEventCounterDecode := bValid;
END_FUNCTION
