(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipEncapsulationHeaderEncode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   EtherNet/IP 封装层（Encapsulation）24 字节报文头编码，全字段小端。
 *   ① 顺序：命令 2 → 数据长度 2 → 会话句柄 4 → 状态 4 → 发送方上下文 8 → 选项 4；
 *   ② 长度字段只统计「命令数据区」字节数，不含这 24 字节头；填整帧长度会让对端
 *      收不足/收超，表现为"偶发超时"而非报错；
 *   ③ 状态字段在请求中必须写 0；非 0 会被对端当作请求失败直接丢弃；
 *   ④ 选项字段保留，恒 0；非 0 的值在 CIP Vol2 中未定义，部分老设备拒收。
 *   本件只做数据变换，不碰 socket 收发（收发归适配层）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《EtherNet/IP Adaptation
 *                         of CIP》Vol 2, Chapter 2「Encapsulation Protocol」2-3 节
 *                         报文头定义、2-4 节命令集；长度上限 65,511 字节见 2-3.2
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DWORD
 * 接口约定 (Contract)   : abyBuf 必须恰为 24 字节；线序小端（低字节在前）
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nCommand : INT  ｜ 命令码 0x0004/0x0063/0x0064/0x0065/0x0066/0x006F/0x0070
// [IN ] nDataLen : DINT ｜ 命令数据区字节数 0..65511（不含 24 字节头）
// [IN ] diSession: DINT ｜ 会话句柄；RegisterSession 前为 0，注册后沿用回执值
// [IN ] dwCtxtLo  : DWORD｜ 发送方上下文低 4 字节（对端原样回送，用于配对）
// [IN ] dwCtxtHi  : DWORD｜ 发送方上下文高 4 字节
// [IN_OUT] abyBuf : ARRAY[0..23] OF BYTE ｜ 输出报文头（调用方预置空间）
// [OUT] bBad      : BOOL ｜ 命令码不在白名单 / 长度越界
// [RET] 成功      : BOOL
// 计算口径 / formula: buf[0..1]=CMD, [2..3]=LEN, [4..7]=SESSION, [8..11]=0, [12..19]=CTX, [20..23]=0（全小端）
// 调用示例 / usage:
//   bOk := FC_DL_EnipEncapsulationHeaderEncode(nCommand := 16#006F, nDataLen := 22,
//            diSession := 16#1234, dwCtxtLo := 1, dwCtxtHi := 0, abyBuf := aHdr, bBad => bB);
// 扫描周期 / scan:  每次组帧调用一次（事件触发）；无内部状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；兼容小端/大端 CPU
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipEncapsulationHeaderEncode : BOOL
VAR_INPUT
    nCommand  : INT;      // 命令码 / Encapsulation command
    nDataLen  : DINT;     // 数据区长度 / Command specific data length
    diSession : DINT;     // 会话句柄 / Session handle
    dwCtxtLo  : DWORD;    // 上下文低 32 位 / Sender context low
    dwCtxtHi  : DWORD;    // 上下文高 32 位 / Sender context high
END_VAR
VAR_IN_OUT
    abyBuf    : ARRAY[0..23] OF BYTE;  // 输出头 / Output header
END_VAR
VAR_OUTPUT
    bBad      : BOOL;     // 入参非法 / Bad input
END_VAR
VAR
    i         : INT;      // 循环量 / Loop index
    dwCmd     : DWORD;    // 命令无符号化 / Command as DWORD
    dwLen     : DWORD;    // 长度无符号化 / Length as DWORD
    dwSess    : DWORD;    // 会话无符号化 / Session as DWORD
END_VAR
VAR CONSTANT
    DL_ENCAP_HDR   : INT  := 24;      // 封装头长度 / Header size
    DL_DATA_MAX    : DINT := 65511;   // 数据区上限 / Max command data
END_VAR

FC_DL_EnipEncapsulationHeaderEncode := FALSE;
bBad := FALSE;
FOR i := 0 TO DL_ENCAP_HDR - 1 DO
    abyBuf[i] := 0;
END_FOR;

// 段 1｜命令白名单：只放行已实现的 7 条，其他命令一律拒绝（避免发出歧义帧）
IF NOT ((nCommand = 16#0004) OR (nCommand = 16#0063) OR (nCommand = 16#0064)
     OR (nCommand = 16#0065) OR (nCommand = 16#0066) OR (nCommand = 16#006F)
     OR (nCommand = 16#0070)) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜长度校验：0 合法（ListServices 无数据），超 65511 必须拒绝而非截断
IF (nDataLen < 0) OR (nDataLen > DL_DATA_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

dwCmd  := DINT_TO_DWORD(nCommand);
dwLen  := DINT_TO_DWORD(nDataLen);
dwSess := DINT_TO_DWORD(diSession);

// 段 3｜小端铺字节：命令与长度各 2 字节，会话 4 字节
abyBuf[0]  := DWORD_TO_BYTE(dwCmd);
abyBuf[1]  := DWORD_TO_BYTE(SHR(dwCmd, 8));
abyBuf[2]  := DWORD_TO_BYTE(dwLen);
abyBuf[3]  := DWORD_TO_BYTE(SHR(dwLen, 8));
abyBuf[4]  := DWORD_TO_BYTE(dwSess);
abyBuf[5]  := DWORD_TO_BYTE(SHR(dwSess, 8));
abyBuf[6]  := DWORD_TO_BYTE(SHR(dwSess, 16));
abyBuf[7]  := DWORD_TO_BYTE(SHR(dwSess, 24));

// 段 4｜状态 4 字节恒 0（请求不得自带状态码）
abyBuf[8]  := 0;
abyBuf[9]  := 0;
abyBuf[10] := 0;
abyBuf[11] := 0;

// 段 5｜发送方上下文 8 字节：对端原样回送，用高低两段承载不丢精度
abyBuf[12] := DWORD_TO_BYTE(dwCtxtLo);
abyBuf[13] := DWORD_TO_BYTE(SHR(dwCtxtLo, 8));
abyBuf[14] := DWORD_TO_BYTE(SHR(dwCtxtLo, 16));
abyBuf[15] := DWORD_TO_BYTE(SHR(dwCtxtLo, 24));
abyBuf[16] := DWORD_TO_BYTE(dwCtxtHi);
abyBuf[17] := DWORD_TO_BYTE(SHR(dwCtxtHi, 8));
abyBuf[18] := DWORD_TO_BYTE(SHR(dwCtxtHi, 16));
abyBuf[19] := DWORD_TO_BYTE(SHR(dwCtxtHi, 24));

// 段 6｜选项 4 字节恒 0
abyBuf[20] := 0;
abyBuf[21] := 0;
abyBuf[22] := 0;
abyBuf[23] := 0;

FC_DL_EnipEncapsulationHeaderEncode := TRUE;
END_FUNCTION
