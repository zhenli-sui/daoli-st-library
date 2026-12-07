(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PnDcpBlockFrameParse
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B4 通信·协议·数据格式（工业以太网与现场总线帧层）
 * 功能 (Function)       :
 *   PROFINET DCP 块级解析（Option/Suboption/BlockLength/BlockQualifier）。
 *     DCP 以"块"为单位：Option 标明块族（1=IP、2=设备属性、3=DHCP、5=控制、6=设备主动），
 *     Suboption 在族内细分，BlockLength 计的是"限定符 + 数据"字节数（不含前 4 字节块头）。
 *     为什么长度要减 2 而不是减 4：BlockLength 从 BlockQualifier 开始计，
 *     按减 4 算会少 2 字节，后续块解析整体错位，表现为"能读到设备名读不到 IP"。
 *     本件只解析块头，不解析块内容语义。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61158 / IEC 61784 系列现场总线类型定义（Type 12 EtherCAT、Type 10 PROFINET、Type 3 PROFIBUS DP、Type 16 Sercos III、CPF 8 CC-Link）与 ETG.1000、PI 规范、CLPA 规范公开字段定义；只取规范常数与字段位宽，不复制第三方实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : Option 1..255；BlockLength 2..255；剩余帧 ≥ BlockLength
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nOption        : INT                    ｜ 块族 Option
// [IN  ] nSubOption     : INT                    ｜ 子项 Suboption
// [IN  ] nBlockLen      : INT                    ｜ BlockLength（限定符+数据）
// [IN  ] nFrameRemain   : INT                    ｜ 本块之后的剩余字节数
// [OUT ] nPayloadLen    : INT                    ｜ 块数据净长 = BlockLength − 2
// [OUT ] nKind          : INT                    ｜ 块族归类 1 IP/2 设备/3 DHCP/5 控制/6 主动/0 未知
// [OUT ] bKnown         : BOOL                   ｜ 块族在已定义集合内
// [OUT ] bLenFits       : BOOL                   ｜ 块长未超出剩余帧
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// 计算口径 / formula: payload = BlockLength − 2 ；fits = BlockLength ≤ remain
// 调用示例 / usage:
//   bV := FC_DL_PnDcpBlockFrameParse(nOption := 1, nSubOption := 2, nBlockLen := 14,
//             nFrameRemain := 40, nPayloadLen => nP, nKind => nK, bKnown => bKn,
//             bLenFits => bF, bOk => bOk);
//     // IP 块、净长 12 字节（IP 地址 4 + 掩码 4 + 网关 4），未越界
// 扫描周期 / scan:  每收到一个 DCP 响应帧时按块循环解析；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PnDcpBlockFrameParse : BOOL
VAR_INPUT
    nOption        : INT                   ;  // 块族 Option / Block option
    nSubOption     : INT                   ;  // 子项 Suboption / Block suboption
    nBlockLen      : INT                   ;  // BlockLength（限定符+数据） / Block length including qualifier
    nFrameRemain   : INT                   ;  // 本块之后的剩余字节数 / Bytes remaining in the frame
END_VAR
VAR_OUTPUT
    nPayloadLen    : INT                   ;  // 块数据净长 = BlockLength − 2 / Block payload length
    nKind          : INT                   ;  // 块族归类 1 IP/2 设备/3 DHCP/5 控制/6 主动/0 未知 / Block family classification
    bKnown         : BOOL                  ;  // 块族在已定义集合内 / Option is a defined family
    bLenFits       : BOOL                  ;  // 块长未超出剩余帧 / Block length fits the remaining bytes
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR CONSTANT
    DL_DCP_HDR           : INT        := 4             ;  // 块头字节数（Opt/Sub/Len） / Block header bytes
    DL_DCP_QUAL          : INT        := 2             ;  // 限定符字节数 / Qualifier bytes
    DL_DCP_IP            : INT        := 1             ;  // IP 块族 / IP block family
    DL_DCP_DEV           : INT        := 2             ;  // 设备属性块族 / Device property family
    DL_DCP_DHCP          : INT        := 3             ;  // DHCP 块族 / DHCP family
    DL_DCP_CTRL          : INT        := 5             ;  // 控制块族 / Control family
    DL_DCP_INIT          : INT        := 6             ;  // 设备主动块族 / Device initiative family
END_VAR

(* 段 0：出口预置 *)
FC_DL_PnDcpBlockFrameParse := FALSE;
bOk := FALSE; bKnown := FALSE; bLenFits := FALSE;
nPayloadLen := 0; nKind := 0;

(* 段 1：全域闸 *)
IF (nOption < 1) OR (nOption > 255) THEN RETURN; END_IF;               // Option 越界 / Option out of range
IF (nSubOption < 0) OR (nSubOption > 255) THEN RETURN; END_IF;         // Suboption 越界 / Suboption out of range
IF (nBlockLen < DL_DCP_QUAL) OR (nBlockLen > 255) THEN RETURN; END_IF; // 块长越界 / Block length out of range
IF (nFrameRemain < 0) OR (nFrameRemain > 1500) THEN RETURN; END_IF;    // 剩余越界 / Remainder out of range

(* 段 2：净长与族归类 *)
nPayloadLen := nBlockLen - DL_DCP_QUAL;                                // 净数据长 / Payload length
bLenFits := nBlockLen <= nFrameRemain;                                 // 是否越界 / Fits the frame
IF nOption = DL_DCP_IP THEN
    nKind := 1; bKnown := TRUE;
ELSIF nOption = DL_DCP_DEV THEN
    nKind := 2; bKnown := TRUE;
ELSIF nOption = DL_DCP_DHCP THEN
    nKind := 3; bKnown := TRUE;
ELSIF nOption = DL_DCP_CTRL THEN
    nKind := 5; bKnown := TRUE;
ELSIF nOption = DL_DCP_INIT THEN
    nKind := 6; bKnown := TRUE;
ELSE
    nKind := 0; bKnown := FALSE;                                       // 未定义族（含 255 All）/ Undefined family
END_IF;
bOk := TRUE;
FC_DL_PnDcpBlockFrameParse := bOk;

END_FUNCTION
