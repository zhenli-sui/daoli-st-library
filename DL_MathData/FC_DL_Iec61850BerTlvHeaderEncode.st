(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec61850BerTlvHeaderEncode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 61850 报文层
 * 功能 (Function)       :
 *   按 ISO/IEC 8825-1（BER）编码一个 TLV 头：标签字节（含类别位、构造位、
 *   高标签号形式）+ 长度字节（短式 / 长式）。“只有头、不含值”，值由调用方
 *   紧随其后写入，避免缓冲区整体搬移。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO/IEC 8825-1:2015
 *                         第 8.1.2 节（标识符八位组）与第 8.1.3 节（长度八位组）；
 *                         标签布局对齐 IEC 61850-8-1:2011 附录 A 的 ASN.1 映射
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算
 * 接口约定 (Contract)   : nDataLen 为值的字节数，不含头；返回 FALSE 时 aHdr 全 0
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nTagClass    : 0=universal 1=application 2=context-specific 3=private（占 bit8..7）
//   bConstructed : TRUE 时置构造位 0x20（SEQUENCE/SET 类必须置位）
//   nTagNumber   : 标签号 0..16383；<31 走单字节，否则走高标签号形式
//   nDataLen     : 值长度 0..65535，仅影响长度字段，不写值
// 计算口径 / formula:
//   byte1 = nTagClass*64 + (32 IF bConstructed) + MIN(nTagNumber, 31)
//   高标签号：后续字节取 7 位/字节、高位为续位 1；16383 = 0xFF 0x7F
//   长度：<=127 单字节；否则 0x80+n 后跟 n 字节大端（n=1..2，本件上限 65535）
// 调用示例 / usage:
//   bOk := FC_DL_Iec61850BerTlvHeaderEncode(nTagClass := 2, bConstructed := TRUE,
//            nTagNumber := 0, nDataLen := nBodyLen, aHdr => aH, nHdrLen => nHL);
//   // 得到 A0 LEN —— confirmed-RequestPDU 的包头
// 扫描周期 / 纯函数，组帧时调用一次；无内部状态，可重入
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// 已知边界 / limit: nDataLen>65535 需改用 3 字节长式，本件直接拒绝（nErr=3）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec61850BerTlvHeaderEncode : BOOL
VAR_INPUT
    nTagClass    : INT;    // 标签类别 0..3
    bConstructed : BOOL;   // 构造位
    nTagNumber   : INT;    // 标签号 0..16383
    nDataLen     : DINT;   // 值长度
END_VAR
VAR_OUTPUT
    aHdr    : ARRAY[1..8] OF INT;   // 头字节
    nHdrLen : INT;                  // 头长度 2..5
    nErr    : INT;                  // 0 正常 / 1 类别越界 / 2 标签号越界 / 3 长度越界
END_VAR
VAR
    i        : INT;
    nTagLen  : INT;
    nLenLen  : INT;
    nBase    : INT;
    nBytes   : INT;
    aTag     : ARRAY[1..3] OF INT;
    aLen     : ARRAY[1..3] OF INT;
END_VAR

// 段 1｜预置
nErr := 0;
nHdrLen := 0;
nTagLen := 0;
nLenLen := 0;
FOR i := 1 TO 8 DO
    aHdr[i] := 0;
END_FOR;
FOR i := 1 TO 3 DO
    aTag[i] := 0;
    aLen[i] := 0;
END_FOR;

// 段 2｜入参守卫（不做钳位，宁可报错也不悄悄改语义）
IF (nTagClass < 0) OR (nTagClass > 3) THEN
    nErr := 1;
    FC_DL_Iec61850BerTlvHeaderEncode := FALSE;
    RETURN;
END_IF;
IF (nTagNumber < 0) OR (nTagNumber > 16383) THEN
    nErr := 2;
    FC_DL_Iec61850BerTlvHeaderEncode := FALSE;
    RETURN;
END_IF;
IF (nDataLen < 0) OR (nDataLen > 65535) THEN
    nErr := 3;
    FC_DL_Iec61850BerTlvHeaderEncode := FALSE;
    RETURN;
END_IF;

// 段 3｜标签字节
nBase := nTagClass * 64;
IF bConstructed THEN
    nBase := nBase + 32;
END_IF;
IF nTagNumber < 31 THEN
    aTag[1] := nBase + nTagNumber;
    nTagLen := 1;
ELSE
    // 高标签号形式：首字节低 5 位全 1，标签号按 7 位一组续写
    aTag[1] := nBase + 31;
    IF nTagNumber < 128 THEN
        aTag[2] := nTagNumber;
        nTagLen := 2;
    ELSE
        aTag[2] := 128 + (nTagNumber / 128);   // 高位组，续位=1
        aTag[3] := nTagNumber MOD 128;         // 末组，续位=0
        nTagLen := 3;
    END_IF;
END_IF;

// 段 4｜长度字节
IF nDataLen <= 127 THEN
    aLen[1] := nDataLen;
    nLenLen := 1;
ELSE
    IF nDataLen <= 255 THEN
        nBytes := 1;
    ELSE
        nBytes := 2;
    END_IF;
    aLen[1] := 128 + nBytes;
    IF nBytes = 1 THEN
        aLen[2] := nDataLen;
    ELSE
        aLen[2] := nDataLen / 256;
        aLen[3] := nDataLen MOD 256;
    END_IF;
    nLenLen := 1 + nBytes;
END_IF;

// 段 5｜拼接
nHdrLen := nTagLen + nLenLen;
FOR i := 1 TO nTagLen DO
    aHdr[i] := aTag[i];
END_FOR;
FOR i := 1 TO nLenLen DO
    aHdr[nTagLen + i] := aLen[i];
END_FOR;
FC_DL_Iec61850BerTlvHeaderEncode := TRUE;
END_FUNCTION
