(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipListIdentityReplyParse
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   ListIdentity（命令 0x0063）响应的身份区解析：把对端自报的厂商号、设备类型、
 *   产品码、版本、序列号、产品名拆出来，供资产清点与连接前准入判断。
 *   ① 混序是这份结构的陷阱：封装层与大部分字段小端，但 sockaddr 里的端口号是
 *      网络字节序（大端），把 44818 当小端读会得到 0xAA0A；本件按标准分别处理；
 *   ② sockaddr 长度固定 16 字节（族 2 + 端口 2 + 地址 4 + 补齐 8），地址全 0 表示
 *      "请向本包源地址回连"，不是错误；
 *   ③ 产品名是长度前缀 1 字节 + 字符，最大 32 字节，超长即判结构坏，不截断充数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《EtherNet/IP Adaptation
 *                         of CIP》Vol 2 第 2-6.7 节（ListIdentity 响应 Identity Item
 *                         结构）与第 2-3.4 节（sockaddr 网络字节序约定）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DWORD
 * 接口约定 (Contract)   : abyBuf 从封装头第 0 字节起；nLen 为整帧实收长度
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN_OUT] abyBuf    : ARRAY[0..255] OF BYTE ｜ 整帧（含 24 字节封装头）
// [IN ] nLen         : DINT ｜ 整帧实收字节数
// [OUT] nVendorId    : INT  ｜ 厂商号（ODVA 分配）
// [OUT] nDeviceType  : INT  ｜ 设备类型（0x0C=通信适配器，0x0E=PLC 等）
// [OUT] nProductCode : INT  ｜ 产品码（厂商内唯一）
// [OUT] nRevMajor    : INT  ｜ 主版本
// [OUT] nRevMinor    : INT  ｜ 次版本
// [OUT] diSerial     : DINT ｜ 序列号（小端 4 字节）
// [OUT] nIpAddrBE    : DWORD｜ sockaddr 内 IP（网络字节序，原样返回，不要当主机序用）
// [OUT] nPortBE      : INT  ｜ sockaddr 内端口（网络字节序，44818 = 0xAF12）
// [OUT] nNameLen     : INT  ｜ 产品名字节数
// [IN_OUT] abyName   : ARRAY[0..31] OF BYTE ｜ 产品名缓冲（调用方预置）
// [OUT] bBad         : BOOL ｜ 项类型非 0x000C / 长度不足 / 名字超 32
// [RET] 成功         : BOOL
// 计算口径 / formula: 身份区起点 = 30；名字偏移 = 63；校验 63 + nNameLen ≤ nLen
// 调用示例 / usage:
//   bOk := FC_DL_EnipListIdentityReplyParse(abyBuf := aRx, nLen := diN,
//            nVendorId => nV, nDeviceType => nDT, nProductCode => nPC,
//            nRevMajor => nRmaj, nRevMinor => nRmin, diSerial => diSn,
//            nIpAddrBE => dwIp, nPortBE => nP, nNameLen => nNL, abyName => aNm, bBad => bB);
// 扫描周期 / scan:  每次收到 ListIdentity 响应调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；显式字节序，平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipListIdentityReplyParse : BOOL
VAR_IN_OUT
    abyBuf      : ARRAY[0..255] OF BYTE;  // 整帧 / Whole frame
    abyName     : ARRAY[0..31] OF BYTE;   // 产品名缓冲 / Product name buffer
END_VAR
VAR_INPUT
    nLen        : DINT;    // 实收长度 / Received length
END_VAR
VAR_OUTPUT
    nVendorId   : INT;     // 厂商号 / Vendor id
    nDeviceType : INT;     // 设备类型 / Device type
    nProductCode: INT;     // 产品码 / Product code
    nRevMajor   : INT;     // 主版本 / Revision major
    nRevMinor   : INT;     // 次版本 / Revision minor
    diSerial    : DINT;    // 序列号 / Serial number
    nIpAddrBE   : DWORD;   // IP（网络序）/ IP network order
    nPortBE     : INT;     // 端口（网络序）/ Port network order
    nNameLen    : INT;     // 名字长度 / Name length
    bBad        : BOOL;    // 坏帧 / Bad frame
END_VAR
VAR
    i           : INT;     // 循环量 / Loop index
    nItemType   : INT;     // 项类型 / Item type
    nItemLen    : DINT;    // 项长度 / Item length
    nNameOff    : DINT;    // 名字偏移 / Name offset
END_VAR
VAR CONSTANT
    DL_ID_OFF      : DINT := 24;   // 项数起点 / Item count offset
    DL_ID_BODY     : DINT := 30;   // 身份区起点 / Identity body offset
    DL_NAME_OFF    : DINT := 63;   // 名字起点 / Product name offset
    DL_NAME_MAX    : INT  := 32;   // 名字上限 / Max name length
    DL_FRAME_MIN   : DINT := 63;   // 最短帧 / Minimum frame
END_VAR

FC_DL_EnipListIdentityReplyParse := FALSE;
nVendorId := 0; nDeviceType := 0; nProductCode := 0;
nRevMajor := 0; nRevMinor := 0; diSerial := 0;
nIpAddrBE := 0; nPortBE := 0; nNameLen := 0;
bBad := FALSE;
FOR i := 0 TO DL_NAME_MAX - 1 DO
    abyName[i] := 0;
END_FOR;

// 段 1｜长度下限
IF nLen < DL_FRAME_MIN THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜项数与项类型：ListIdentity 响应只应有 1 项、类型 0x000C
IF (BYTE_TO_INT(abyBuf[DL_ID_OFF]) + BYTE_TO_INT(abyBuf[DL_ID_OFF + 1]) * 256) < 1 THEN
    bBad := TRUE;
    RETURN;
END_IF;
nItemType := BYTE_TO_INT(abyBuf[DL_ID_OFF + 2]) + BYTE_TO_INT(abyBuf[DL_ID_OFF + 3]) * 256;
IF nItemType <> 16#000C THEN
    bBad := TRUE;
    RETURN;
END_IF;
nItemLen := BYTE_TO_INT(abyBuf[DL_ID_OFF + 4]) + BYTE_TO_INT(abyBuf[DL_ID_OFF + 5]) * 256;
IF (DL_ID_BODY + nItemLen) > nLen THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜sockaddr：族(小端 2) / 端口(网络序) / 地址(原序 4) / 补齐 8
nPortBE  := BYTE_TO_INT(abyBuf[DL_ID_BODY + 2]) * 256 + BYTE_TO_INT(abyBuf[DL_ID_BODY + 3]);
nIpAddrBE := SHL(BYTE_TO_DWORD(abyBuf[DL_ID_BODY + 4]), 24)
           OR SHL(BYTE_TO_DWORD(abyBuf[DL_ID_BODY + 5]), 16)
           OR SHL(BYTE_TO_DWORD(abyBuf[DL_ID_BODY + 6]), 8)
           OR BYTE_TO_DWORD(abyBuf[DL_ID_BODY + 7]);

// 段 4｜身份字段（小端）
nVendorId    := BYTE_TO_INT(abyBuf[48]) + BYTE_TO_INT(abyBuf[49]) * 256;
nDeviceType  := BYTE_TO_INT(abyBuf[50]) + BYTE_TO_INT(abyBuf[51]) * 256;
nProductCode := BYTE_TO_INT(abyBuf[52]) + BYTE_TO_INT(abyBuf[53]) * 256;
nRevMajor    := BYTE_TO_INT(abyBuf[54]);
nRevMinor    := BYTE_TO_INT(abyBuf[55]);
diSerial     := DWORD_TO_DINT(BYTE_TO_DWORD(abyBuf[58]) OR SHL(BYTE_TO_DWORD(abyBuf[59]), 8)
                OR SHL(BYTE_TO_DWORD(abyBuf[60]), 16) OR SHL(BYTE_TO_DWORD(abyBuf[61]), 24));

// 段 5｜产品名：长度前缀 1 字节，超 32 即结构坏
nNameLen := BYTE_TO_INT(abyBuf[62]);
IF (nNameLen < 0) OR (nNameLen > DL_NAME_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
nNameOff := DL_NAME_OFF;
IF (nNameOff + nNameLen) > nLen THEN
    bBad := TRUE;
    RETURN;
END_IF;
FOR i := 0 TO nNameLen - 1 DO
    abyName[i] := abyBuf[nNameOff + i];
END_FOR;

FC_DL_EnipListIdentityReplyParse := TRUE;
END_FUNCTION
