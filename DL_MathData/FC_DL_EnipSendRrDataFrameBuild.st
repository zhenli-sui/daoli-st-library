(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipSendRrDataFrameBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   组一条 SendRRData（命令 0x006F，未连接报文）完整帧：24 字节封装头 +
 *   接口句柄 2 + 超时 2 + 项数 2 + 空地址项 + 未连接数据项 + CIP 报文体。
 *   ① 空地址项必须存在且长度 0——它是 CIP 与 TCP/IP 的解耦位，省掉会让对端把
 *      数据项的 4 字节头当成地址来读；
 *   ② 未连接数据项类型 0x00B2，长度 = CIP 报文体字节数，不含 2 字节序号
 *      （未连接报文没有序号）；
 *   ③ 接口句柄恒 0（CIP 封装不区分网卡），超时字段以秒计、0 表示由对端默认。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《EtherNet/IP Adaptation
 *                         of CIP》Vol 2, Chapter 2 第 2-6.3 节（SendRRData 数据区
 *                         布局：接口句柄/超时/CPF）；CIP 报文结构见 Vol 1 第 2 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DWORD
 * 接口约定 (Contract)   : abyCip 前 nCipLen 字节有效；abyFrame 需 ≥ 384 字节
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] diSession : DINT ｜ 会话句柄（RegisterSession 回执值；未注册填 0）
// [IN ] dwCtxtLo  : DWORD ｜ 上下文低 32 位（用于请求/响应配对）
// [IN ] dwCtxtHi  : DWORD ｜ 上下文高 32 位
// [IN ] nTimeout  : INT   ｜ 超时秒数 0..255（0 = 对端默认，通常 5）
// [IN ] abyCip    : ARRAY[0..255] OF BYTE ｜ CIP 报文体（服务码 + 路径 + 数据）
// [IN ] nCipLen   : DINT  ｜ CIP 报文体字节数 1..255
// [IN_OUT] abyFrame: ARRAY[0..383] OF BYTE ｜ 输出整帧
// [OUT] nFrameLen : DINT ｜ 整帧字节数
// [OUT] bBad      : BOOL ｜ CIP 长度越界 / 超时字段越界
// [RET] 成功      : BOOL
// 计算口径 / formula: FRAME = 24(头) + 2(句柄) + 2(超时) + 2(项数) + 4(空地址项) + 4(数据项头) + nCip = 38 + nCip
// 调用示例 / usage:
//   bOk := FC_DL_EnipSendRrDataFrameBuild(diSession := diS, dwCtxtLo := 1, dwCtxtHi := 0,
//            nTimeout := 5, abyCip := aCip, nCipLen := 12, abyFrame := aTx,
//            nFrameLen => diLen, bBad => bB);
// 扫描周期 / scan:  每次请求调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipSendRrDataFrameBuild : BOOL
VAR_INPUT
    diSession : DINT;     // 会话句柄 / Session handle
    dwCtxtLo  : DWORD;    // 上下文低 / Context low
    dwCtxtHi  : DWORD;    // 上下文高 / Context high
    nTimeout  : INT;      // 超时秒 / Timeout seconds
    nCipLen   : DINT;     // CIP 长度 / CIP length
END_VAR
VAR_IN_OUT
    abyCip    : ARRAY[0..255] OF BYTE;    // CIP 报文体 / CIP body
    abyFrame  : ARRAY[0..383] OF BYTE;    // 输出整帧 / Output frame
END_VAR
VAR_OUTPUT
    nFrameLen : DINT;     // 整帧长度 / Frame length
    bBad      : BOOL;     // 入参非法 / Bad input
END_VAR
VAR
    i         : INT;      // 循环量 / Loop index
    nOff      : DINT;     // 写指针 / Write offset
    nPayload  : DINT;     // 封装数据区长度 / Encapsulation payload
    dwTmp     : DWORD;    // 临时 / Temp
    aHdr      : ARRAY[0..23] OF BYTE;   // 封装头 / Encap header
    bHdrOk    : BOOL;     // 头编码结果 / Header ok
END_VAR
VAR CONSTANT
    DL_ENCAP_HDR  : DINT := 24;   // 封装头 / Encap header
    DL_IFACE_H    : DINT := 2;    // 接口句柄 / Interface handle
    DL_CIP_MAX    : DINT := 255;  // CIP 上限 / Max CIP length
    DL_FRAME_MAX  : DINT := 384;  // 帧缓冲上限 / Frame buffer
END_VAR

FC_DL_EnipSendRrDataFrameBuild := FALSE;
nFrameLen := 0;
bBad := FALSE;
FOR i := 0 TO DL_FRAME_MAX - 1 DO
    abyFrame[i] := 0;
END_FOR;

// 段 1｜CIP 长度与超时校验：CIP 报文体至少 1 字节（服务码），超 255 需上层拆包
IF (nCipLen < 1) OR (nCipLen > DL_CIP_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nTimeout < 0) OR (nTimeout > 255) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜封装数据区 = 句柄2 + 超时2 + 项数2 + 空地址项4 + 未连接项头4 + CIP
nPayload := 2 + 2 + 2 + 4 + 4 + nCipLen;
IF (DL_ENCAP_HDR + nPayload) > DL_FRAME_MAX THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜封装头（命令 0x006F）
bHdrOk := FC_DL_EnipEncapsulationHeaderEncode(nCommand := 16#006F, nDataLen := nPayload,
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
nOff := nOff + DL_IFACE_H;
abyFrame[nOff] := DWORD_TO_BYTE(DINT_TO_DWORD(nTimeout));
abyFrame[nOff + 1] := 0;
nOff := nOff + 2;
abyFrame[nOff] := 2; abyFrame[nOff + 1] := 0;   // 两项：空地址 + 未连接数据
nOff := nOff + 2;

// 段 5｜空地址项：类型 0x0000、长度 0（必须存在）
abyFrame[nOff] := 16#00; abyFrame[nOff + 1] := 16#00;
abyFrame[nOff + 2] := 0; abyFrame[nOff + 3] := 0;
nOff := nOff + 4;

// 段 6｜未连接数据项头：类型 0x00B2、长度 = CIP 长度
abyFrame[nOff] := 16#B2; abyFrame[nOff + 1] := 16#00;
dwTmp := DINT_TO_DWORD(nCipLen);
abyFrame[nOff + 2] := DWORD_TO_BYTE(dwTmp);
abyFrame[nOff + 3] := DWORD_TO_BYTE(SHR(dwTmp, 8));
nOff := nOff + 4;

// 段 7｜CIP 报文体原序拷贝
FOR i := 0 TO DINT_TO_INT(nCipLen) - 1 DO
    abyFrame[nOff + i] := abyCip[i];
END_FOR;
nOff := nOff + nCipLen;

nFrameLen := nOff;
FC_DL_EnipSendRrDataFrameBuild := TRUE;
END_FUNCTION
