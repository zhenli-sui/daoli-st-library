(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaSecureSeqFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·OPC UA 二进制（安全通道序号头）
 * 功能 (Function)       : 解码 UA-TCP 报文头之后的 16 字节安全通道头：通道号、令牌号、
 *                         序号、请求号，四者均 UInt32 小端、紧邻排列。序号是 OPC UA 的
 *                         重放防护核心：对端要求序号严格递增，收到乱序或回退会直接
 *                         断链（Bad_SequenceNumberInvalid）。故解码后必须能判定"是否
 *                         连续"，本件输出预期下一序号并给出连续性标志，供上层决定
 *                         是丢弃还是断链重连——这比事后抓包定位快得多。
 *                         通道号为 0 在 MSG/CLO 帧中不合法（0 仅用于 OPN 请求），
 *                         出现即说明接收缓冲区错位，本件直接判坏。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6 第 6.7.2~6.7.4 节
 *                         安全通道与服务请求头结构、Part 4 第 5.5.2 节序号规则；
 *                         连续性判定为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；BYTE→DWORD 拼接。
 * 接口约定 (Contract)   : 入参为报文头之后的 16 字节（不含 8 字节 UA-TCP 头）。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] arrBuf     : ARRAY[0..15] OF BYTE ｜ 头后 16 字节原始缓冲
// [IN   ] dwLastSeq  : DWORD ｜ 上一帧序号（首帧填 0）
// [OUT  ] dwChannel  : DWORD ｜ 安全通道号
// [OUT  ] dwToken    : DWORD ｜ 令牌号
// [OUT  ] dwSeqNo    : DWORD ｜ 本帧序号
// [OUT  ] dwReqId    : DWORD ｜ 请求号
// [OUT  ] dwNextSeq  : DWORD ｜ 预期下一序号
// [OUT  ] bContinuity: BOOL ｜ 序号连续（本帧 = 上帧 + 1）
// [OUT  ] bBad       : BOOL ｜ 入参非法（通道号 0 或序号 0）
// [RET  ] 解码成功   : BOOL
// 计算口径 / formula: 四字段各 4 字节小端；下一序号=本帧+1；连续=本帧−上帧=1
// 调用示例 / usage:
//   bOk := FC_DL_OpcUaSecureSeqFrameDecode(arrBuf := arrIn, dwLastSeq := dwPrev,
//           dwChannel => dwCh, dwToken => dwTk, dwSeqNo => dwSq, dwReqId => dwRq,
//           dwNextSeq => dwNx, bContinuity => bCt, bBad => bB);
// 扫描周期 / 事件触发（每收到一帧调用一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；仅解码，不校验签名与证书
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaSecureSeqFrameDecode : BOOL
VAR_INPUT
    arrBuf    : ARRAY[0..15] OF BYTE;   // 缓冲 / Raw buffer
    dwLastSeq : DWORD;                  // 上一序号 / Last sequence
END_VAR
VAR_OUTPUT
    dwChannel   : DWORD;   // 通道号 / Secure channel id
    dwToken     : DWORD;   // 令牌号 / Token id
    dwSeqNo     : DWORD;   // 序号 / Sequence number
    dwReqId     : DWORD;   // 请求号 / Request id
    dwNextSeq   : DWORD;   // 下一序号 / Next sequence
    bContinuity : BOOL;    // 连续 / Continuous
    bBad        : BOOL;    // 入参非法 / Bad input
END_VAR

// 段 1｜预置
FC_DL_OpcUaSecureSeqFrameDecode := FALSE;
dwChannel := 0;
dwToken := 0;
dwSeqNo := 0;
dwReqId := 0;
dwNextSeq := 0;
bContinuity := FALSE;
bBad := FALSE;

// 段 2｜逐字段拼接（小端：低字节在前）
dwChannel := BYTE_TO_DWORD(arrBuf[0])
             OR SHL(BYTE_TO_DWORD(arrBuf[1]), 8)
             OR SHL(BYTE_TO_DWORD(arrBuf[2]), 16)
             OR SHL(BYTE_TO_DWORD(arrBuf[3]), 24);
dwToken := BYTE_TO_DWORD(arrBuf[4])
           OR SHL(BYTE_TO_DWORD(arrBuf[5]), 8)
           OR SHL(BYTE_TO_DWORD(arrBuf[6]), 16)
           OR SHL(BYTE_TO_DWORD(arrBuf[7]), 24);
dwSeqNo := BYTE_TO_DWORD(arrBuf[8])
           OR SHL(BYTE_TO_DWORD(arrBuf[9]), 8)
           OR SHL(BYTE_TO_DWORD(arrBuf[10]), 16)
           OR SHL(BYTE_TO_DWORD(arrBuf[11]), 24);
dwReqId := BYTE_TO_DWORD(arrBuf[12])
           OR SHL(BYTE_TO_DWORD(arrBuf[13]), 8)
           OR SHL(BYTE_TO_DWORD(arrBuf[14]), 16)
           OR SHL(BYTE_TO_DWORD(arrBuf[15]), 24);

// 段 3｜合法性：通道号与序号均不得为 0（0 仅出现在 OPN 请求，不在本件口径内）
IF (dwChannel = 0) OR (dwSeqNo = 0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜连续性：UA 要求序号严格递增 1，回退或跳号对端会断链
dwNextSeq := dwSeqNo + 1;
IF (dwLastSeq > 0) AND (dwSeqNo = dwLastSeq + 1) THEN
    bContinuity := TRUE;
END_IF;

FC_DL_OpcUaSecureSeqFrameDecode := TRUE;
END_FUNCTION
