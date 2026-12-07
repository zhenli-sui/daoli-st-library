(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaTcpHeaderFramePack
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·OPC UA 二进制（UA TCP 报文头）
 * 功能 (Function)       : OPC UA UA-TCP 报文头组包。报文头固定 8 字节：3 字节 ASCII 报文
 *                         类型 + 1 字节分块标志 + 4 字节总长度。三个坑必须写死：
 *                         ① 总长度字段是**含头在内**的整帧字节数，不含头会让对端一直等
 *                         剩余 8 字节，表现为"连接建立后无响应"；② 长度是 UInt32 小端，
 *                         写大端会让对端把帧长读成天文数字并直接断链；③ 分块标志只有
 *                         C(中间)/F(末块)/A(中止) 三种，首块也用 C，不存在 S。
 *                         报文类型用整数编码输入，避免源码里直书字符串（平台字符串
 *                         转义差异大，且 ST 字符串比较各平台行为不一）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6《Mappings》
 *                         第 7.1.2 节 UA-TCP 报文头结构与第 6.7.2 节 MessageSize 定义；
 *                         整数编码映射与三坑校验为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；DWORD 移位与字节截取。
 * 接口约定 (Contract)   : 报文类型 0~5，分块 16#41/16#43/16#46，长度字节。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nMsgType : INT  ｜ 0=HEL 1=ACK 2=ERR 3=OPN 4=CLO 5=MSG
// [IN   ] byChunk  : BYTE ｜ 分块标志 16#43=C 16#46=F 16#41=A
// [IN   ] nBodyLen : DINT ｜ 报文体长度（不含 8 字节头）
// [OUT  ] arrHdr   : ARRAY[0..7] OF BYTE ｜ 8 字节报文头
// [OUT  ] nTotalLen: DINT ｜ 整帧长度（=头 8 + 体长）
// [OUT  ] bBad     : BOOL ｜ 入参非法
// [RET  ] 组包成功 : BOOL
// 计算口径 / formula: b0..b2=类型 ASCII；b3=分块标志；b4..b7=总长小端
// 调用示例 / usage:
//   bOk := FC_DL_OpcUaTcpHeaderFramePack(nMsgType := 5, byChunk := 16#46,
//           nBodyLen := 1016, arrHdr => arrH, nTotalLen => nTot, bBad => bB);
//           // MSG/F，总长 1024
// 扫描周期 / 事件触发（每次组帧调用一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；仅组头，不负责分块与加密
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaTcpHeaderFramePack : BOOL
VAR_INPUT
    nMsgType : INT;    // 报文类型码 / Message type code
    byChunk  : BYTE;   // 分块标志 / Chunk type
    nBodyLen : DINT;   // 体长度 [byte] / Body length [byte]
END_VAR
VAR_OUTPUT
    arrHdr    : ARRAY[0..7] OF BYTE;   // 报文头 / Header bytes
    nTotalLen : DINT;                  // 整帧长度 [byte] / Total frame length
    bBad      : BOOL;                  // 入参非法 / Bad input
END_VAR
VAR
    dwTotal : DWORD;   // 总长无符号化 / Total as unsigned
    i       : INT;     // 循环变量 / Loop index
END_VAR
VAR CONSTANT
    DL_HDR_LEN : DINT := 8;            // 头长度 [byte] / Header length
    DL_LEN_MAX : DINT := 16777216;     // 帧长上限 [byte] / Frame length ceiling
END_VAR

// 段 1｜预置
FC_DL_OpcUaTcpHeaderFramePack := FALSE;
nTotalLen := 0;
bBad := FALSE;
FOR i := 0 TO 7 BY 1 DO
    arrHdr[i] := BYTE#0;
END_FOR;

// 段 2｜域闸：体长为负无意义；总长越界（UA 建议上限 16MB）判非法
IF (nBodyLen < 0) OR (nBodyLen > DL_LEN_MAX - DL_HDR_LEN) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜分块标志只允许 C/F/A
IF (byChunk <> 16#43) AND (byChunk <> 16#46) AND (byChunk <> 16#41) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜报文类型 → 3 字节 ASCII（整数映射，不在源码里直书字符串）
CASE nMsgType OF
    0:   // HEL = 16#48 16#45 16#4C
        arrHdr[0] := 16#48;
        arrHdr[1] := 16#45;
        arrHdr[2] := 16#4C;
    1:   // ACK = 16#41 16#43 16#4B
        arrHdr[0] := 16#41;
        arrHdr[1] := 16#43;
        arrHdr[2] := 16#4B;
    2:   // ERR = 16#45 16#52 16#52
        arrHdr[0] := 16#45;
        arrHdr[1] := 16#52;
        arrHdr[2] := 16#52;
    3:   // OPN = 16#4F 16#50 16#4E
        arrHdr[0] := 16#4F;
        arrHdr[1] := 16#50;
        arrHdr[2] := 16#4E;
    4:   // CLO = 16#43 16#4C 16#4F
        arrHdr[0] := 16#43;
        arrHdr[1] := 16#4C;
        arrHdr[2] := 16#4F;
    5:   // MSG = 16#4D 16#53 16#47
        arrHdr[0] := 16#4D;
        arrHdr[1] := 16#53;
        arrHdr[2] := 16#47;
ELSE
    bBad := TRUE;   // 未知类型不猜，直接拒
    RETURN;
END_CASE;

// 段 5｜分块标志与总长（小端，含头）
arrHdr[3] := byChunk;
nTotalLen := nBodyLen + DL_HDR_LEN;
dwTotal := DINT_TO_DWORD(nTotalLen);
arrHdr[4] := DWORD_TO_BYTE(dwTotal);
arrHdr[5] := DWORD_TO_BYTE(SHR(dwTotal, 8));
arrHdr[6] := DWORD_TO_BYTE(SHR(dwTotal, 16));
arrHdr[7] := DWORD_TO_BYTE(SHR(dwTotal, 24));

FC_DL_OpcUaTcpHeaderFramePack := TRUE;
END_FUNCTION
