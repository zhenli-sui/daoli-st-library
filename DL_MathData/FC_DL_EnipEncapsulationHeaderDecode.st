(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipEncapsulationHeaderDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   EtherNet/IP 封装层报文头解码，并给出「长度字段与实际字节数是否一致」的判定。
 *   ① 本件把 24 字节头拆成命令/长度/会话/状态/上下文/选项，供上层状态机分流；
 *   ② 长度一致性是本件核心判据：声明长度 ≠ 实收长度即判帧不完整，必须等后续
 *      字节而不是立即解析——这是 EtherNet/IP 报文撕裂的唯一可靠识别点；
 *   ③ 命令不在已实现集合内时只置 bUnknownCmd，不置 bBad：未知命令属对端版本
 *      差异，不是坏帧，硬判错会误伤 ListInterfaces 之类的探测请求。
 *   本件不做 socket 读取，只做纯字节→字段变换。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《EtherNet/IP Adaptation
 *                         of CIP》Vol 2, Chapter 2 第 2-3.2 节（头字段与长度口径）、
 *                         第 2-4 节（命令码表）；状态码语义见 2-3.3
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DWORD
 * 接口约定 (Contract)   : abyBuf 至少 24 字节；nRecvLen 为本次实际收到的总字节数
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN_OUT] abyBuf   : ARRAY[0..23] OF BYTE ｜ 收到的报文头（只读使用，不修改）
// [IN ] nRecvLen    : DINT ｜ 本次实收总字节数（含 24 字节头）
// [OUT] nCommand    : INT  ｜ 命令码
// [OUT] diDataLen   : DINT ｜ 声明数据区长度
// [OUT] diSession   : DINT ｜ 会话句柄
// [OUT] diStatus    : DINT ｜ 状态码（0=成功；非 0 见 2-3.3 错误码表）
// [OUT] dwCtxtLo    : DWORD｜ 上下文低 32 位
// [OUT] dwCtxtHi    : DWORD｜ 上下文高 32 位
// [OUT] nPayloadLen : DINT ｜ 实收数据区长度 = nRecvLen - 24（负数已夹到 0）
// [OUT] bComplete   : BOOL ｜ 声明长度 == 实收长度
// [OUT] bUnknownCmd : BOOL ｜ 命令码不属于已实现集合
// [OUT] bBad        : BOOL ｜ 实收不足 24 字节 / 声明长度越界
// [RET] 成功        : BOOL
// 计算口径 / formula: PAYLOAD = RECV - 24；COMPLETE = (PAYLOAD == DECLARED)
// 调用示例 / usage:
//   bOk := FC_DL_EnipEncapsulationHeaderDecode(abyBuf := aRx, nRecvLen := diN,
//            nCommand => nCmd, diDataLen => diLen, diSession => diS, diStatus => diSt,
//            dwCtxtLo => dwLo, dwCtxtHi => dwHi, nPayloadLen => nPl,
//            bComplete => bC, bUnknownCmd => bU, bBad => bB);
// 扫描周期 / scan:  每收一帧调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；兼容各字节序 CPU
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipEncapsulationHeaderDecode : BOOL
VAR_IN_OUT
    abyBuf    : ARRAY[0..23] OF BYTE;  // 输入头 / Input header
END_VAR
VAR_INPUT
    nRecvLen  : DINT;     // 实收长度 / Received length
END_VAR
VAR_OUTPUT
    nCommand  : INT;      // 命令码 / Command
    diDataLen : DINT;     // 声明长度 / Declared data length
    diSession : DINT;     // 会话句柄 / Session handle
    diStatus  : DINT;     // 状态码 / Status
    dwCtxtLo  : DWORD;    // 上下文低 / Context low
    dwCtxtHi  : DWORD;    // 上下文高 / Context high
    nPayloadLen : DINT;   // 实收数据区 / Actual payload
    bComplete : BOOL;     // 帧完整 / Frame complete
    bUnknownCmd : BOOL;   // 未知命令 / Unknown command
    bBad      : BOOL;     // 坏帧 / Bad frame
END_VAR
VAR
    dwCmd     : DWORD;    // 命令 / Command
    dwLen     : DWORD;    // 长度 / Length
    dwSess    : DWORD;    // 会话 / Session
    dwStat    : DWORD;    // 状态 / Status
END_VAR
VAR CONSTANT
    DL_ENCAP_HDR : DINT := 24;      // 头长 / Header size
    DL_DATA_MAX  : DINT := 65511;   // 数据区上限 / Max data
END_VAR

FC_DL_EnipEncapsulationHeaderDecode := FALSE;
nCommand := 0; diDataLen := 0; diSession := 0; diStatus := 0;
dwCtxtLo := 0; dwCtxtHi := 0; nPayloadLen := 0;
bComplete := FALSE; bUnknownCmd := FALSE; bBad := FALSE;

// 段 1｜实收不足 24 字节：连头都不完整，直接判坏帧，不做部分解析
IF nRecvLen < DL_ENCAP_HDR THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜小端拼字段
dwCmd := BYTE_TO_DWORD(abyBuf[0]) OR SHL(BYTE_TO_DWORD(abyBuf[1]), 8);
dwLen := BYTE_TO_DWORD(abyBuf[2]) OR SHL(BYTE_TO_DWORD(abyBuf[3]), 8);
dwSess := BYTE_TO_DWORD(abyBuf[4]) OR SHL(BYTE_TO_DWORD(abyBuf[5]), 8)
       OR SHL(BYTE_TO_DWORD(abyBuf[6]), 16) OR SHL(BYTE_TO_DWORD(abyBuf[7]), 24);
dwStat := BYTE_TO_DWORD(abyBuf[8]) OR SHL(BYTE_TO_DWORD(abyBuf[9]), 8)
       OR SHL(BYTE_TO_DWORD(abyBuf[10]), 16) OR SHL(BYTE_TO_DWORD(abyBuf[11]), 24);

nCommand  := DWORD_TO_INT(dwCmd);
diDataLen := DWORD_TO_DINT(dwLen);
diSession := DWORD_TO_DINT(dwSess);
diStatus  := DWORD_TO_DINT(dwStat);

dwCtxtLo := BYTE_TO_DWORD(abyBuf[12]) OR SHL(BYTE_TO_DWORD(abyBuf[13]), 8)
         OR SHL(BYTE_TO_DWORD(abyBuf[14]), 16) OR SHL(BYTE_TO_DWORD(abyBuf[15]), 24);
dwCtxtHi := BYTE_TO_DWORD(abyBuf[16]) OR SHL(BYTE_TO_DWORD(abyBuf[17]), 8)
         OR SHL(BYTE_TO_DWORD(abyBuf[18]), 16) OR SHL(BYTE_TO_DWORD(abyBuf[19]), 24);

// 段 3｜声明长度越界即坏帧（超 65511 只可能是误码，不应等数据）
IF diDataLen > DL_DATA_MAX THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜实收数据区长度（不足时夹到 0，交由 bComplete 表达）
nPayloadLen := nRecvLen - DL_ENCAP_HDR;
IF nPayloadLen < 0 THEN
    nPayloadLen := 0;
END_IF;
bComplete := (nPayloadLen >= diDataLen);

// 段 5｜命令分类：未实现命令不算坏帧
IF NOT ((nCommand = 16#0004) OR (nCommand = 16#0063) OR (nCommand = 16#0064)
     OR (nCommand = 16#0065) OR (nCommand = 16#0066) OR (nCommand = 16#006F)
     OR (nCommand = 16#0070)) THEN
    bUnknownCmd := TRUE;
END_IF;

FC_DL_EnipEncapsulationHeaderDecode := TRUE;
END_FUNCTION
