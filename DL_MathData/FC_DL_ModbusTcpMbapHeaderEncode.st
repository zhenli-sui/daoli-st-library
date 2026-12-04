(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTcpMbapHeaderEncode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·Modbus-TCP
 * 功能 (Function)       :
 *   Modbus-TCP 的 MBAP 报文头（7 字节）编码：事务标识 2 + 协议标识 2 + 长度 2 + 单元标识 1。
 *   ① 长度字段的口径最容易写错：它统计的是「单元标识 1 字节 + PDU 总长」，
 *      不包含 MBAP 自身前 6 字节，也不包含任何 TCP/IP 头；按「整帧长度」填会把
 *      对端读成超长帧并等到超时才放弃（表现为"偶发无响应"而非报错）；
 *   ② 协议标识在 Modbus 上恒为 0，填 502（端口号）是常见混淆——对端直接丢弃；
 *   ③ PDU 最大 253 字节（RS485 ADU 256 减去地址与 CRC 的继承上限），
 *      超过时不得静默截断，必须回 bBad 让上层拆包。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 4.1 节（MBAP 报文头）与第 6 章
 *                         （PDU 长度上限）；Modbus Messaging on TCP/IP
 *                         Implementation Guide V1.0b 第 3.1 节（长度字段口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；仅 BYTE/DWORD
 * 接口约定 (Contract)   : 输出为线序 b0~b6（大端）；nLenField 供报文比较使用
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nTransId  : DINT ｜ 事务标识 0..65535，由发起端自增（回绕合法，不判错）
// [IN ] nPduLen   : INT  ｜ PDU 字节数（功能码起算）1..253
// [IN ] nUnitId   : INT ｜ 单元标识 0..255；0 为广播（无响应），1..247 从站
// [OUT] b0..b6    : BYTE ｜ MBAP 七字节线序：TID_H TID_L PID_H PID_L LEN_H LEN_L UID
// [OUT] nLenField : INT ｜ 长度字段值 = 1 + nPduLen（供上层核对）
// [OUT] bBad      : BOOL ｜ 入参越界（事务号超 16 位 / PDU 空或超 253 / 单元号超界）
// [RET] 成功      : BOOL
// 计算口径 / formula: LEN = 1 + PDU_LEN；TID/PID/LEN 均大端
// 调用示例 / usage:
//   bOk := FC_DL_ModbusTcpMbapHeaderEncode(nTransId := 4660, nPduLen := 5,
//            nUnitId := 1, b0 => nB0, b1 => nB1, b2 => nB2, b3 => nB3,
//            b4 => nB4, b5 => nB5, b6 => nB6, nLenField => nLen, bBad => bB);
// 扫描周期 / scan:  每发一帧调用一次（事件触发，非周期任务）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；不依赖字节序硬件
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusTcpMbapHeaderEncode : BOOL
VAR_INPUT
    nTransId : DINT;    // 事务标识 / Transaction identifier
    nPduLen  : INT;     // PDU 长度 / PDU length
    nUnitId  : INT;     // 单元标识 / Unit identifier
END_VAR
VAR_OUTPUT
    b0       : BYTE;    // TID 高字节 / TID high
    b1       : BYTE;    // TID 低字节 / TID low
    b2       : BYTE;    // PID 高字节 / PID high (恒 0)
    b3       : BYTE;    // PID 低字节 / PID low  (恒 0)
    b4       : BYTE;    // LEN 高字节 / Length high
    b5       : BYTE;    // LEN 低字节 / Length low
    b6       : BYTE;    // 单元标识 / Unit identifier
    nLenField : INT;    // 长度字段 / Length field value
    bBad     : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    dwTid : DWORD;      // 事务号无符号化 / Unsigned transaction id
END_VAR
VAR CONSTANT
    DL_TID_MAX : DINT := 65535;   // 事务号上限 / TID ceiling
    DL_PDU_MIN : INT := 1;        // 最短 PDU（仅功能码）/ Minimum PDU
    DL_PDU_MAX : INT := 253;      // 最长 PDU / Maximum PDU
END_VAR

FC_DL_ModbusTcpMbapHeaderEncode := FALSE;
b0 := 0; b1 := 0; b2 := 0; b3 := 0; b4 := 0; b5 := 0; b6 := 0;
nLenField := 0;
bBad := FALSE;

// 段 1｜入参校验：任一项越界即整体拒绝，不做截断式"容错"
IF (nTransId < 0) OR (nTransId > DL_TID_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nPduLen < DL_PDU_MIN) OR (nPduLen > DL_PDU_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nUnitId < 0) OR (nUnitId > 255) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜长度字段 = 单元标识 1 + PDU（不含 MBAP 前 6 字节）
nLenField := nPduLen + 1;

// 段 3｜大端铺字节
dwTid := DINT_TO_DWORD(nTransId);
b0 := DWORD_TO_BYTE(SHR(dwTid, 8));
b1 := DWORD_TO_BYTE(dwTid);
b2 := 0;    // 协议标识恒 0，非端口 502
b3 := 0;
b4 := DWORD_TO_BYTE(SHR(INT_TO_DWORD(nLenField), 8));
b5 := DWORD_TO_BYTE(INT_TO_DWORD(nLenField));
b6 := DWORD_TO_BYTE(INT_TO_DWORD(nUnitId));

FC_DL_ModbusTcpMbapHeaderEncode := TRUE;
END_FUNCTION
