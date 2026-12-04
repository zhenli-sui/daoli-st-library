(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTcpMbapHeaderDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·Modbus-TCP
 * 功能 (Function)       :
 *   解析收到的 MBAP 七字节头，输出事务标识、协议标识、长度字段、单元标识与推算 PDU 长度。
 *   校验三件事：① 协议标识必须为 0（非 0 说明对端不是 Modbus，或该连接被复用于别的协议，
 *   此时必须断链重建而不是丢帧重试）；② 长度字段 2..254（1+PDU，PDU 至少 1 字节功能码）；
 *   ③ 与实收字节数的一致性由上层用 nPduLen 与 (nRecvLen-7) 比较，本件不越权判定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 4.1 节；Modbus Messaging on TCP/IP
 *                         Implementation Guide V1.0b 第 3.1/3.2 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；仅 BYTE/INT/DINT
 * 接口约定 (Contract)   : 入口为线序 b0~b6，不做字节交换；长度字段原样输出
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] b0..b6   : BYTE ｜ 收到的前七字节（b0 为事务标识高字节）
// [OUT] nTransId : DINT ｜ 事务标识 0..65535
// [OUT] nProtoId : INT  ｜ 协议标识，正常 0
// [OUT] nLenField: INT ｜ 长度字段原始值（含单元标识）
// [OUT] nUnitId  : INT ｜ 单元标识 0..255
// [OUT] nPduLen  : INT ｜ 推算 PDU 长度 = nLenField - 1
// [OUT] bProtoOk : BOOL ｜ 协议标识 == 0
// [OUT] bLenOk   : BOOL ｜ 长度字段在 2..254
// [OUT] bBad     : BOOL ｜ 结构性非法（bBad = NOT(bProtoOk AND bLenOk)）
// [RET] 头可用     : BOOL（bBad 取反，供 IF NOT ... THEN 早退）
// 计算口径 / formula: TID = b0*256 + b1；PID = b2*256 + b3；LEN = b4*256 + b5；PDU = LEN-1
// 调用示例 / usage:
//   bOk := FC_DL_ModbusTcpMbapHeaderDecode(b0 := aBuf[1], b1 := aBuf[2], b2 := aBuf[3],
//            b3 := aBuf[4], b4 := aBuf[5], b5 := aBuf[6], b6 := aBuf[7],
//            nTransId => nTid, nProtoId => nPid, nLenField => nLen,
//            nUnitId => nUid, nPduLen => nPdu, bProtoOk => bP, bLenOk => bL, bBad => bB);
// 扫描周期 / scan:  每收到一帧头调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusTcpMbapHeaderDecode : BOOL
VAR_INPUT
    b0 : BYTE;      // TID 高字节 / TID high
    b1 : BYTE;      // TID 低字节 / TID low
    b2 : BYTE;      // PID 高字节 / PID high
    b3 : BYTE;      // PID 低字节 / PID low
    b4 : BYTE;      // LEN 高字节 / Length high
    b5 : BYTE;      // LEN 低字节 / Length low
    b6 : BYTE;      // 单元标识 / Unit id
END_VAR
VAR_OUTPUT
    nTransId : DINT;   // 事务标识 / Transaction id
    nProtoId : INT;    // 协议标识 / Protocol id
    nLenField : INT;   // 长度字段 / Length field
    nUnitId  : INT;    // 单元标识 / Unit id
    nPduLen  : INT;    // 推算 PDU 长度 / Derived PDU length
    bProtoOk : BOOL;   // 协议标识正确 / Protocol id ok
    bLenOk   : BOOL;   // 长度字段合理 / Length plausible
    bBad     : BOOL;   // 结构性非法 / Malformed
END_VAR
VAR CONSTANT
    DL_LEN_MIN : INT := 2;      // 1(UID) + 1(功能码)
    DL_LEN_MAX : INT := 254;    // 1(UID) + 253(PDU)
END_VAR

FC_DL_ModbusTcpMbapHeaderDecode := FALSE;
nTransId := 0; nProtoId := 0; nLenField := 0; nUnitId := 0; nPduLen := 0;
bProtoOk := FALSE; bLenOk := FALSE; bBad := TRUE;

// 段 1｜逐字段大端还原（乘法不用移位，避免 DWORD 位宽差异）
nTransId := BYTE_TO_DINT(b0) * 256 + BYTE_TO_DINT(b1);
nProtoId := BYTE_TO_INT(b2) * 256 + BYTE_TO_INT(b3);
nLenField := BYTE_TO_INT(b4) * 256 + BYTE_TO_INT(b5);
nUnitId := BYTE_TO_INT(b6);

// 段 2｜两项独立判定，分开输出便于现场定位（协议错 vs 长度错处置不同）
bProtoOk := (nProtoId = 0);
bLenOk := (nLenField >= DL_LEN_MIN) AND (nLenField <= DL_LEN_MAX);

// 段 3｜PDU 长度只在长度字段合理时推算，否则保持 0
IF bLenOk THEN
    nPduLen := nLenField - 1;
ELSE
    nPduLen := 0;
END_IF;

bBad := NOT (bProtoOk AND bLenOk);
FC_DL_ModbusTcpMbapHeaderDecode := NOT bBad;
END_FUNCTION
