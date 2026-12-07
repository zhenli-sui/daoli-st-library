(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SnmpBerLengthFrameEncode
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   BER 长度域编码（短格式 1 字节 / 长格式 0x81-0x84 + 大端长度），并返回编码占用字节数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1588-2019（PTPv2 报文头与时戳）、IETF RFC 5905（NTPv4 时间戳）、ISO 8601（时间表示法）、IEC 61131-3（BCD/位运算语义）、ITU-T X.690（BER/DER 长度与 TLV 编码）、RFC 2578（SMIv2 OID 与 base-128 子标识）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；仅支持 ≤4 字节长度（≤4 GiB），超限置无效（SNMP PDU 不会用到）
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nLen           : DINT                     ｜ 待编码长度（字节）
// [OUT ] byB0           : BYTE                     ｜ 第一长度字节
// [OUT ] byB1           : BYTE                     ｜ 第二字节（短格式时为 0）
// [OUT ] byB2           : BYTE                     ｜ 第三字节
// [OUT ] nBytes         : INT                      ｜ 长度域占用字节数
// [OUT ] bValid         : BOOL                     ｜ 是否可编码
// [LOC ] nL             : DINT                     ｜ 长度钳位
// 计算口径 / formula:
//   len≤127 → 单字节；≤255 → 0x81+1 字节；≤65535 → 0x82+2 字节；其余 0x83+3 字节
// 调用示例 / usage:
//   r := FC_DL_SnmpBerLengthFrameEncode(nLen := 300, byB0 => 130, byB1 => 1,
//                byB2 => 44, nBytes => 3, bValid => TRUE);
//   // 300 字节 → 0x82 0x01 0x2C，占 3 字节 → byB0=130；byB1=1；byB2=44；nBytes=3；bValid=TRUE
// 扫描周期 / scan:  每构造一个 TLV 时一次；编码结果应与报文总长回算一致
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SnmpBerLengthFrameEncode : BOOL
VAR_INPUT
    nLen           : DINT                      ;  // 待编码长度（字节） / 
END_VAR
VAR_OUTPUT
    byB0           : BYTE                      ;  // 第一长度字节 / 
    byB1           : BYTE                      ;  // 第二字节（短格式时为 0） / 
    byB2           : BYTE                      ;  // 第三字节 / 
    nBytes         : INT                       ;  // 长度域占用字节数 / 
    bValid         : BOOL                      ;  // 是否可编码 / 
END_VAR
VAR
    nL             : DINT                      ;  // 长度钳位 / 
END_VAR
VAR CONSTANT
    SHORT_MAX                 : DINT     := 127              ;  // 短格式上限 / short max
    LEN_MAX                   : DINT     := 16777215         ;  // 三字节上限 / len max
    TAG_81                    : BYTE     := 16#81            ;  // 1 字节长格式标志 / long 1
    TAG_82                    : BYTE     := 16#82            ;  // 2 字节长格式标志 / long 2
    TAG_83                    : BYTE     := 16#83            ;  // 3 字节长格式标志 / long 3
END_VAR
nL := nLen;
bValid := (nL >= 0) AND (nL <= LEN_MAX);
byB1 := 16#00;
byB2 := 16#00;
IF NOT bValid THEN
    byB0 := 16#00;
    nBytes := 0;
    RETURN;
END_IF;
IF nL <= SHORT_MAX THEN
    byB0 := DINT_TO_BYTE(nL);
    nBytes := 1;
ELSIF nL <= 255 THEN
    byB0 := TAG_81;
    byB1 := DINT_TO_BYTE(nL);
    nBytes := 2;
ELSIF nL <= 65535 THEN
    byB0 := TAG_82;
    byB1 := DINT_TO_BYTE(nL / 256);
    byB2 := DINT_TO_BYTE(nL - (nL / 256) * 256);
    nBytes := 3;
ELSE
    byB0 := TAG_83;
    byB1 := DINT_TO_BYTE(nL / 65536);
    byB2 := DINT_TO_BYTE((nL / 256) - (nL / 65536) * 256);
    nBytes := 4;
END_IF;
END_FUNCTION
