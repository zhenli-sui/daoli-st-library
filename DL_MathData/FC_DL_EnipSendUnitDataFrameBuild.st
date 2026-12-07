(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipSendUnitDataFrameBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   组一条 SendUnitData（命令 0x0070，已连接报文）完整帧：24 字节封装头 +
 *   接口句柄 2 + 超时 2 + 项数 2 + 连接地址项（类型 0x000C，长度 4，连接号）+
 *   连接数据项（类型 0x00A1，长度 2+n，序号 2 字节 + 数据）。
 *   ① 已连接报文与未连接报文的差别只有两处：地址项由"空"换成"连接号"、数据项由
 *      0x00B2 换成 0x00A1 且前缀 2 字节序号；混用会对端回 0x0001 无效命令；
 *   ② 序号（Sequence Count）是已连接链路的丢帧判据：对端收到不连号即判丢帧，
 *      本件只负责把这个数原样装进数据项，连号判定交 FC_DL_EnipConnectedSeqTrack；
 *   ③ 连接号取 Forward Open 回执里的 O→T 连接号（低字节在前），不是会话句柄。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《EtherNet/IP Adaptation
 *                         of CIP》Vol 2 第 2-6.4 节（SendUnitData 数据区布局）与
 *                         第 2-6.6 节（已连接地址/数据项定义）；序号语义见 CIP Vol 1
 *                         第 3-5.5.2 节 Connection Parameters
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DWORD
 * 接口约定 (Contract)   : diConnId 为 32 位连接号，按小端写入；abyFrame ≥ 384 字节
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] diSession : DINT ｜ 会话句柄
// [IN ] dwCtxtLo  : DWORD ｜ 上下文低 32 位
// [IN ] dwCtxtHi  : DWORD ｜ 上下文高 32 位
// [IN ] diConnId  : DINT ｜ 已连接连接号（Forward Open 回执 O→T）
// [IN ] nSeq      : INT  ｜ 序号 0..65535（每帧 +1，回绕合法）
// [IN ] nTimeout  : INT  ｜ 超时秒数 0..255
// [IN ] abyData   : ARRAY[0..255] OF BYTE ｜ 已连接数据（不含序号）
// [IN ] nDataLen  : DINT ｜ 数据字节数 1..255
// [IN_OUT] abyFrame: ARRAY[0..383] OF BYTE ｜ 输出整帧
// [OUT] nFrameLen : DINT ｜ 整帧字节数
// [OUT] bBad      : BOOL ｜ 长度/序号/超时越界
// [RET] 成功      : BOOL
// 计算口径 / formula: FRAME = 24(头)+2(句柄)+2(超时)+2(项数)+8(连接地址项)+6(数据项头含序号)+n = 44 + n
// 调用示例 / usage:
//   bOk := FC_DL_EnipSendUnitDataFrameBuild(diSession := diS, dwCtxtLo := 1, dwCtxtHi := 0,
//            diConnId := diCid, nSeq := nSq, nTimeout := 5, abyData := aD, nDataLen := 18,
//            abyFrame := aTx, nFrameLen => diLen, bBad => bB);
// 扫描周期 / scan:  每个 RPI 周期组一帧；无内部状态（序号由调用方自增）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipSendUnitDataFrameBuild : BOOL
VAR_INPUT
    diSession : DINT;     // 会话句柄 / Session handle
    dwCtxtLo  : DWORD;    // 上下文低 / Context low
    dwCtxtHi  : DWORD;    // 上下文高 / Context high
    diConnId  : DINT;     // 连接号 / Connection id
    nSeq      : INT;      // 序号 / Sequence count
    nTimeout  : INT;      // 超时秒 / Timeout seconds
    nDataLen  : DINT;     // 数据长度 / Data length
END_VAR
VAR_IN_OUT
    abyData   : ARRAY[0..255] OF BYTE;    // 已连接数据 / Connected data
    abyFrame  : ARRAY[0..383] OF BYTE;    // 输出整帧 / Output frame
END_VAR
VAR_OUTPUT
    nFrameLen : DINT;     // 整帧长度 / Frame length
    bBad      : BOOL;     // 入参非法 / Bad input
END_VAR
VAR
    i         : INT;      // 循环量 / Loop index
    nOff      : DINT;     // 写指针 / Write offset
    nPayload  : DINT;     // 封装数据区 / Encapsulation payload
    dwTmp     : DWORD;    // 临时 / Temp
    aHdr      : ARRAY[0..23] OF BYTE;   // 封装头 / Encap header
    bHdrOk    : BOOL;     // 头编码结果 / Header ok
END_VAR
VAR CONSTANT
    DL_ENCAP_HDR : DINT := 24;    // 封装头 / Encap header
    DL_DATA_MAX  : DINT := 255;   // 数据上限 / Max data
    DL_FRAME_MAX : DINT := 384;   // 帧缓冲 / Frame buffer
END_VAR

FC_DL_EnipSendUnitDataFrameBuild := FALSE;
nFrameLen := 0;
bBad := FALSE;
FOR i := 0 TO DL_FRAME_MAX - 1 DO
    abyFrame[i] := 0;
END_FOR;

// 段 1｜入参校验
IF (nDataLen < 1) OR (nDataLen > DL_DATA_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nSeq < 0) OR (nSeq > 65535) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nTimeout < 0) OR (nTimeout > 255) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜封装数据区 = 句柄2 + 超时2 + 项数2 + 连接地址项8 + 连接数据项(4+2+n)
nPayload := 2 + 2 + 2 + 8 + 4 + 2 + nDataLen;
IF (DL_ENCAP_HDR + nPayload) > DL_FRAME_MAX THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜封装头（命令 0x0070）
bHdrOk := FC_DL_EnipEncapsulationHeaderEncode(nCommand := 16#0070, nDataLen := nPayload,
          diSession := diSession, dwCtxtLo := dwCtxtLo, dwCtxtHi := dwCtxtHi,
          abyBuf := aHdr, bBad => bBad);
IF NOT bHdrOk THEN
    RETURN;
END_IF;
FOR i := 0 TO DL_ENCAP_HDR - 1 DO
    abyFrame[i] := aHdr[i];
END_FOR;
nOff := DL_ENCAP_HDR;

// 段 4｜接口句柄 0 + 超时 + 项数 2
abyFrame[nOff] := 0; abyFrame[nOff + 1] := 0;
nOff := nOff + 2;
abyFrame[nOff] := DWORD_TO_BYTE(DINT_TO_DWORD(nTimeout));
abyFrame[nOff + 1] := 0;
nOff := nOff + 2;
abyFrame[nOff] := 2; abyFrame[nOff + 1] := 0;
nOff := nOff + 2;

// 段 5｜连接地址项：类型 0x000C、长度 4、连接号小端
abyFrame[nOff] := 16#0C; abyFrame[nOff + 1] := 16#00;
abyFrame[nOff + 2] := 4;  abyFrame[nOff + 3] := 0;
dwTmp := DINT_TO_DWORD(diConnId);
abyFrame[nOff + 4] := DWORD_TO_BYTE(dwTmp);
abyFrame[nOff + 5] := DWORD_TO_BYTE(SHR(dwTmp, 8));
abyFrame[nOff + 6] := DWORD_TO_BYTE(SHR(dwTmp, 16));
abyFrame[nOff + 7] := DWORD_TO_BYTE(SHR(dwTmp, 24));
nOff := nOff + 8;

// 段 6｜连接数据项：类型 0x00A1、长度 2+n、序号 + 数据
abyFrame[nOff] := 16#A1; abyFrame[nOff + 1] := 16#00;
dwTmp := DINT_TO_DWORD(nDataLen + 2);
abyFrame[nOff + 2] := DWORD_TO_BYTE(dwTmp);
abyFrame[nOff + 3] := DWORD_TO_BYTE(SHR(dwTmp, 8));
dwTmp := DINT_TO_DWORD(nSeq);
abyFrame[nOff + 4] := DWORD_TO_BYTE(dwTmp);
abyFrame[nOff + 5] := DWORD_TO_BYTE(SHR(dwTmp, 8));
nOff := nOff + 6;

// 段 7｜数据原序拷贝
FOR i := 0 TO DINT_TO_INT(nDataLen) - 1 DO
    abyFrame[nOff + i] := abyData[i];
END_FOR;
nOff := nOff + nDataLen;

nFrameLen := nOff;
FC_DL_EnipSendUnitDataFrameBuild := TRUE;
END_FUNCTION
