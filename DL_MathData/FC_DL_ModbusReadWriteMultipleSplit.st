(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusReadWriteMultipleSplit
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·Modbus 复合请求
 * 功能 (Function)       :
 *   拆解「读/写多个寄存器」复合请求（功能码 0x17），并校验三段长度互锁。
 *   请求布局：FC(1) ReadAddr(2) ReadQty(2) WriteAddr(2) WriteQty(2) ByteCount(1) Values(2N)
 *   为什么值得单独做：0x17 是唯一"一个来回既读又写"的标准功能码，做批量设定值下发
 *   时能把扫描周期砍一半（先写后读，读回的是写入后的新值，天然带确认语义）。
 *   但它的 ByteCount 与 WriteQty 是冗余字段，现场大量从站只校验前者、不校验后者，
 *   或者反过来；一旦两者不一致，会出现"写入长度错位但返回 0x06 异常"的假象，
 *   让人误判成寄存器地址非法。本件把两个口径都算出来并分别给 bQtyMatch/bLenMatch，
 *   使故障能定位到"是数量字段错还是长度字段错"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus 应用协议规范
 *                         V1.1b3 第 6.17 节（0x17 Read/Write Multiple Registers）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 INT/BOOL/BYTE
 * 接口约定 (Contract)   : 只拆字段，不改字节序；值区偏移给调用方自行解释
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] aPdu     : ARRAY[0..127] OF BYTE ｜ 请求 PDU 全字节（含功能码）
// [IN ] nLen     : INT ｜ 有效字节数
// [OUT] nReadAddr : INT ｜ 读起始地址
// [OUT] nReadQty  : INT ｜ 读寄存器个数（1..125）
// [OUT] nWriteAddr: INT ｜ 写起始地址
// [OUT] nWriteQty : INT ｜ 写寄存器个数（1..121）
// [OUT] nByteCnt  : INT ｜ 报文声明的字节数
// [OUT] nValOff   : INT ｜ 写入值区起始下标（=10）
// [OUT] bQtyMatch : BOOL｜ ByteCount = 2 × WriteQty
// [OUT] bLenMatch : BOOL｜ 总长 = 10 + ByteCount（无尾部多余字节）
// [OUT] bRangeOk  : BOOL｜ 读/写数量在规范上限内
// [OUT] nBadField : INT ｜ 1=功能码 2=长度不足 3=数量越界 4=字节数不符 5=尾部多余 0=正常
// 计算口径 / formula: nExpectBytes = nWriteQty * 2；nExpectLen = 10 + nByteCnt
// 调用示例 / usage:
//   bOk := FC_DL_ModbusReadWriteMultipleSplit(aPdu := aReq, nLen := nL,
//            nReadAddr => nRa, nReadQty => nRq, nWriteAddr => nWa, nWriteQty => nWq,
//            nByteCnt => nBc, nValOff => nVo, bQtyMatch => bQm, bLenMatch => bLm,
//            bRangeOk => bRo, nBadField => nBf);
//   IF bQm AND bLm AND bRo THEN 下发 := TRUE; END_IF
// 扫描周期 / scan:  组帧/收帧时单次调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusReadWriteMultipleSplit : BOOL
VAR_INPUT
    aPdu : ARRAY[0..127] OF BYTE;
    nLen : INT;
END_VAR
VAR_OUTPUT
    nReadAddr  : INT;
    nReadQty   : INT;
    nWriteAddr : INT;
    nWriteQty  : INT;
    nByteCnt   : INT;
    nValOff    : INT;
    bQtyMatch  : BOOL;
    bLenMatch  : BOOL;
    bRangeOk   : BOOL;
    nBadField  : INT;
END_VAR
VAR
    nHi : INT;
    nLo : INT;
    nExpectLen : INT;
END_VAR

nReadAddr  := 0;
nReadQty   := 0;
nWriteAddr := 0;
nWriteQty  := 0;
nByteCnt   := 0;
nValOff    := 0;
bQtyMatch  := FALSE;
bLenMatch  := FALSE;
bRangeOk   := FALSE;
nBadField  := 0;

// 段 1｜功能码与最小长度：FC + 4×2 字节 + 1 字节数 = 10
IF nLen < 1 THEN
    nBadField := 2;
    FC_DL_ModbusReadWriteMultipleSplit := FALSE;
    RETURN;
END_IF;
IF BYTE_TO_INT(aPdu[0]) <> 23 THEN
    nBadField := 1;
    FC_DL_ModbusReadWriteMultipleSplit := FALSE;
    RETURN;
END_IF;
IF nLen < 10 THEN
    nBadField := 2;
    FC_DL_ModbusReadWriteMultipleSplit := FALSE;
    RETURN;
END_IF;

// 段 2｜大端拆 16 位：高字节在前（Modbus 固定大端，与寄存器内部字序无关）
nHi := BYTE_TO_INT(aPdu[1]);
nLo := BYTE_TO_INT(aPdu[2]);
nReadAddr := nHi * 256 + nLo;

nHi := BYTE_TO_INT(aPdu[3]);
nLo := BYTE_TO_INT(aPdu[4]);
nReadQty := nHi * 256 + nLo;

nHi := BYTE_TO_INT(aPdu[5]);
nLo := BYTE_TO_INT(aPdu[6]);
nWriteAddr := nHi * 256 + nLo;

nHi := BYTE_TO_INT(aPdu[7]);
nLo := BYTE_TO_INT(aPdu[8]);
nWriteQty := nHi * 256 + nLo;

nByteCnt := BYTE_TO_INT(aPdu[9]);
nValOff  := 10;

// 段 3｜数量上限：读最多 125、写最多 121（规范给的余量差 4 个寄存器，勿自行统一）
bRangeOk := TRUE;
IF (nReadQty < 1) OR (nReadQty > 125) THEN
    bRangeOk := FALSE;
    nBadField := 3;
END_IF;
IF (nWriteQty < 1) OR (nWriteQty > 121) THEN
    bRangeOk := FALSE;
    nBadField := 3;
END_IF;

// 段 4｜两处冗余长度口径分别判定
bQtyMatch := (nByteCnt = nWriteQty * 2);
IF NOT bQtyMatch AND (nBadField = 0) THEN
    nBadField := 4;
END_IF;

nExpectLen := 10 + nByteCnt;
bLenMatch := (nLen = nExpectLen);
IF NOT bLenMatch AND (nBadField = 0) THEN
    nBadField := 5;
END_IF;

FC_DL_ModbusReadWriteMultipleSplit := bQtyMatch AND bLenMatch AND bRangeOk;
END_FUNCTION
