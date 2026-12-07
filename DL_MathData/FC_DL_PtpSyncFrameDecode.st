(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PtpSyncFrameDecode
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   解析 PTPv2 报文头前 8 字节：消息类型、版本、报文长度、域号与两步标志位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；大端解析（IEEE 1588 全网络字节序）；数组按元素赋值，示例以 [..] 简写
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rBuf           : ARRAY[0..7] OF BYTE      ｜ 报文头 8 字节（大端）
// [OUT ] nMsgType       : INT                      ｜ 消息类型 0..15
// [OUT ] nVersion       : INT                      ｜ PTP 版本
// [OUT ] nMsgLen        : INT                      ｜ 报文长度（字节）
// [OUT ] nDomain        : INT                      ｜ 域号
// [OUT ] bTwoStep       : BOOL                     ｜ 两步时戳标志
// [OUT ] bValid         : BOOL                     ｜ 类型与版本是否合法
// [LOC ] nLen           : INT                      ｜ 长度工作值
// 计算口径 / formula:
//   type=buf0&0x0F；ver=buf1/16；len=buf2*256+buf3；domain=buf4；twoStep=(buf6&0x02)≠0
// 调用示例 / usage:
//   r := FC_DL_PtpSyncFrameDecode(rBuf := [16#00, 16#02, 16#00, 16#2C, 16#00, 16#00, 16#02, 16#00], nMsgType => 0, nVersion => 0,
//                nMsgLen => 44, nDomain => 0, bTwoStep => TRUE,
//                bValid => FALSE);
//   // Sync 报文、PTPv2、44 字节、域 0、两步时戳 → nMsgType=0；nVersion=0；nMsgLen=44；nDomain=0；bTwoStep=TRUE；bValid=FALSE
// 扫描周期 / scan:  每收到一帧调用一次（事件任务内）；解析只读缓冲区，不做校验和判断
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PtpSyncFrameDecode : BOOL
VAR_INPUT
    rBuf           : ARRAY[0..7] OF BYTE       ;  // 报文头 8 字节（大端） / 
END_VAR
VAR_OUTPUT
    nMsgType       : INT                       ;  // 消息类型 0..15 / 
    nVersion       : INT                       ;  // PTP 版本 / 
    nMsgLen        : INT                       ;  // 报文长度（字节） / 
    nDomain        : INT                       ;  // 域号 / 
    bTwoStep       : BOOL                      ;  // 两步时戳标志 / 
    bValid         : BOOL                      ;  // 类型与版本是否合法 / 
END_VAR
VAR
    nLen           : INT                       ;  // 长度工作值 / 
END_VAR
VAR CONSTANT
    TYPE_SYNC                 : INT      := 0                ;  // Sync 消息类型 / msg sync
    VER_PTP2                  : INT      := 2                ;  // PTPv2 版本号 / ptp v2
END_VAR
nMsgType := BYTE_TO_INT(rBuf[0]) - 16 * (BYTE_TO_INT(rBuf[0]) / 16);
nVersion := BYTE_TO_INT(rBuf[1]) / 16;
nLen := BYTE_TO_INT(rBuf[2]) * 256 + BYTE_TO_INT(rBuf[3]);
nMsgLen := nLen;
nDomain := BYTE_TO_INT(rBuf[4]);
bTwoStep := (rBuf[6] AND 16#02) <> 0;
bValid := (nMsgType <= 15) AND (nVersion >= VER_PTP2) AND (nLen >= 34);
END_FUNCTION
