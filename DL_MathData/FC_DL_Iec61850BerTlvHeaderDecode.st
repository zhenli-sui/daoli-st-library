(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec61850BerTlvHeaderDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 61850 报文层
 * 功能 (Function)       :
 *   解码 BER TLV 头并做三道规范校验：① 不定长形式（0x80）在本库一律拒绝
 *   （61850 的 MMS/SV 报文全部使用确定长度）；② 长式长度前导 0 字节属非最短
 *   编码，拒绝；③ 长式长度仅 1 字节且值 <128 也属非最短编码，拒绝。
 *   非最短编码在多数栈上能“读懂但重编码后字节变长”，是互操作故障的常见根因。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO/IEC 8825-1:2015
 *                         第 8.1.3.4 节（长度八位组的短式与长式）、第 8.1.3.5 节
 *                         （最短编码要求）；IEC 61850-8-1:2011 附录 A
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算
 * 接口约定 (Contract)   : nStart 为 1 基首字节下标；越界一律 nErr<>0 且输出归零
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBuf[1..256] : 报文缓冲（字节值 0..255）
//   nStart       : 头的起始下标（1 基）
//   nAvail       : 从 nStart 起可用字节数
// 输出：
//   nTagClass / bConstructed / nTagNumber : 标签三元组
//   nDataLen : 值长度（不含头）；nHdrLen : 头字节数（2..7）
//   nErr : 0 正常 / 1 缓冲越界 / 2 不定长被拒 / 3 长式前导 0 / 4 长式非最短
//          / 5 长度字段截断 / 6 标签号溢出
// 计算口径 / formula:
//   首字节 bit8..7 = 类别，bit6 = 构造，bit5..1 = 标签号（=31 则进高标签号）
//   首字节<0x80 为短式长度；否则低 7 位 = 后续字节数 n，值 = 大端 n 字节
// 调用示例 / usage:
//   bOk := FC_DL_Iec61850BerTlvHeaderDecode(aBuf := aRx, nStart := 1,
//            nAvail := nRxLen, nTagNumber => nTag, nDataLen => nVal,
//            nHdrLen => nHL, nErr => nE);
// 扫描周期 / 收到一帧后对每个嵌套层各调一次；纯函数无状态
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec61850BerTlvHeaderDecode : BOOL
VAR_INPUT
    aBuf   : ARRAY[1..256] OF INT;
    nStart : INT;
    nAvail : INT;
END_VAR
VAR_OUTPUT
    nTagClass    : INT;
    bConstructed : BOOL;
    nTagNumber   : INT;
    nDataLen     : DINT;
    nHdrLen      : INT;
    nErr         : INT;
END_VAR
VAR
    i      : INT;
    b1     : INT;
    nPos   : INT;
    nLen   : INT;
    nBytes : INT;
    nVal   : DINT;
    bCont  : BOOL;
    nGuard : INT;
END_VAR

// 段 1｜预置
nTagClass := 0;
bConstructed := FALSE;
nTagNumber := 0;
nDataLen := 0;
nHdrLen := 0;
nErr := 0;

// 段 2｜入参守卫
IF (nStart < 1) OR (nAvail < 2) OR ((nStart + nAvail - 1) > 256) THEN
    nErr := 1;
    FC_DL_Iec61850BerTlvHeaderDecode := FALSE;
    RETURN;
END_IF;
FOR i := nStart TO (nStart + nAvail - 1) DO
    IF (aBuf[i] < 0) OR (aBuf[i] > 255) THEN
        nErr := 1;
        FC_DL_Iec61850BerTlvHeaderDecode := FALSE;
        RETURN;
    END_IF;
END_FOR;

// 段 3｜标签
b1 := aBuf[nStart];
nTagClass := b1 / 64;
bConstructed := ((b1 MOD 64) / 32) = 1;
nTagNumber := b1 MOD 32;
nPos := nStart + 1;
IF nTagNumber = 31 THEN
    // 高标签号：最多 3 字节，累计不超过 16383 以防溢出成负数
    nTagNumber := 0;
    bCont := TRUE;
    nGuard := 0;
    WHILE bCont AND (nGuard < 3) DO
        IF nPos > (nStart + nAvail - 1) THEN
            nErr := 5;
            nTagNumber := 0;
            FC_DL_Iec61850BerTlvHeaderDecode := FALSE;
            RETURN;
        END_IF;
        b1 := aBuf[nPos];
        bCont := (b1 MOD 128) <> b1;   // 高位置 1 表示还有后续
        nTagNumber := nTagNumber * 128 + (b1 MOD 128);
        IF nTagNumber > 16383 THEN
            nErr := 6;
            nTagNumber := 0;
            FC_DL_Iec61850BerTlvHeaderDecode := FALSE;
            RETURN;
        END_IF;
        nPos := nPos + 1;
        nGuard := nGuard + 1;
    END_WHILE;
END_IF;

// 段 4｜长度
IF nPos > (nStart + nAvail - 1) THEN
    nErr := 5;
    FC_DL_Iec61850BerTlvHeaderDecode := FALSE;
    RETURN;
END_IF;
nLen := aBuf[nPos];
nPos := nPos + 1;
IF nLen < 128 THEN
    // 短式
    nDataLen := nLen;
ELSE
    nBytes := nLen MOD 128;
    IF nBytes = 0 THEN
        nErr := 2;             // 0x80 不定长：本库不接受分块报文
        FC_DL_Iec61850BerTlvHeaderDecode := FALSE;
        RETURN;
    END_IF;
    IF nBytes > 4 THEN
        nErr := 5;
        FC_DL_Iec61850BerTlvHeaderDecode := FALSE;
        RETURN;
    END_IF;
    IF (nPos + nBytes - 1) > (nStart + nAvail - 1) THEN
        nErr := 5;
        FC_DL_Iec61850BerTlvHeaderDecode := FALSE;
        RETURN;
    END_IF;
    IF aBuf[nPos] = 0 THEN
        nErr := 3;             // 前导 0：非最短编码
        FC_DL_Iec61850BerTlvHeaderDecode := FALSE;
        RETURN;
    END_IF;
    nVal := 0;
    FOR i := 1 TO nBytes DO
        nVal := nVal * 256 + aBuf[nPos + i - 1];
    END_FOR;
    IF (nBytes = 1) AND (nVal < 128) THEN
        nErr := 4;             // 该用短式却用长式
        FC_DL_Iec61850BerTlvHeaderDecode := FALSE;
        RETURN;
    END_IF;
    nDataLen := nVal;
    nPos := nPos + nBytes;
END_IF;

// 段 5｜头长与总量校验
nHdrLen := nPos - nStart;
IF (nHdrLen + nDataLen) > nAvail THEN
    nErr := 5;                 // 声明长度超出实际到达字节，按截断处理
    FC_DL_Iec61850BerTlvHeaderDecode := FALSE;
    RETURN;
END_IF;
FC_DL_Iec61850BerTlvHeaderDecode := TRUE;
END_FUNCTION
