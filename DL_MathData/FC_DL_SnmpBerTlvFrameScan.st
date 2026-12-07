(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SnmpBerTlvFrameScan
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   扫描一个 BER TLV 头：返回标签、长度、头字节数与负载偏移，供 SNMP/ASN.1 报文分段处理。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；长格式长度上限 3 字节；数组不足时报 bComplete=FALSE 而不是读越界
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rBuf           : ARRAY[0..7] OF BYTE      ｜ TLV 起始 8 字节
// [IN  ] nAvail         : INT                      ｜ 缓冲区可用字节数
// [OUT ] byTag          : BYTE                     ｜ 标签字节
// [OUT ] nLen           : DINT                     ｜ 负载长度
// [OUT ] nHdrLen        : INT                      ｜ 头部字节数（标签+长度域）
// [OUT ] bComplete      : BOOL                     ｜ 头是否完整
// [OUT ] bLongForm      : BOOL                     ｜ 是否长格式长度
// [LOC ] nLenBytes      : INT                      ｜ 长度字节数
// [LOC ] nI             : INT                      ｜ 下标
// [LOC ] nL             : DINT                     ｜ 长度累加
// [LOC ] byB            : BYTE                     ｜ 当前字节
// 计算口径 / formula:
//   len<0x80 短格式；否则低 7 位为长度字节数；hdr=1+nLenBytes；payload off=hdr
// 调用示例 / usage:
//   r := FC_DL_SnmpBerTlvFrameScan(rBuf := [16#30, 16#82, 16#01, 16#2C, 16#02, 16#01, 16#01, 16#00], nAvail := 8, byTag => 48,
//                nLen => 300, nHdrLen => 4, bComplete => TRUE,
//                bLongForm => TRUE);
//   // 0x30 长格式 2 字节长度 → 负载 300 字节，头 4 字节 → byTag=48；nLen=300；nHdrLen=4；bComplete=TRUE；bLongForm=TRUE
// 扫描周期 / scan:  每段报文扫描一次；嵌套 TLV 由调用方递归，本函数不做递归
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SnmpBerTlvFrameScan : BOOL
VAR_INPUT
    rBuf           : ARRAY[0..7] OF BYTE       ;  // TLV 起始 8 字节 / 
    nAvail         : INT                       ;  // 缓冲区可用字节数 / 
END_VAR
VAR_OUTPUT
    byTag          : BYTE                      ;  // 标签字节 / 
    nLen           : DINT                      ;  // 负载长度 / 
    nHdrLen        : INT                       ;  // 头部字节数（标签+长度域） / 
    bComplete      : BOOL                      ;  // 头是否完整 / 
    bLongForm      : BOOL                      ;  // 是否长格式长度 / 
END_VAR
VAR
    nLenBytes      : INT                       ;  // 长度字节数 / 
    nI             : INT                       ;  // 下标 / 
    nL             : DINT                      ;  // 长度累加 / 
    byB            : BYTE                      ;  // 当前字节 / 
END_VAR
VAR CONSTANT
    TAG_80                    : BYTE     := 16#80            ;  // 长格式前缀 / long prefix
    HDR_MAX                   : INT      := 8                ;  // 头部最大字节 / max header
END_VAR
byTag := rBuf[0];
bLongForm := (rBuf[1] AND TAG_80) <> 0;
bComplete := FALSE;
nLen := 0;
nHdrLen := 0;
IF NOT bLongForm THEN
    nLen := BYTE_TO_DINT(rBuf[1]);
    nHdrLen := 2;
    bComplete := nAvail >= 2;
    RETURN;
END_IF;
nLenBytes := BYTE_TO_INT(rBuf[1] AND 16#7F);
IF (nLenBytes < 1) OR (nLenBytes > 3) THEN
    RETURN;
END_IF;
IF nAvail < (2 + nLenBytes) THEN
    RETURN;
END_IF;
nL := 0;
FOR nI := 0 TO nLenBytes - 1 DO
    byB := rBuf[2 + nI];
    nL := nL * 256 + BYTE_TO_DINT(byB);
END_FOR;
nLen := nL;
nHdrLen := 2 + nLenBytes;
bComplete := TRUE;
END_FUNCTION
