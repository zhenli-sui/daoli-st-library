(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EcatDatagramFrameEncode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B4 通信·协议·数据格式（工业以太网与现场总线帧层）
 * 功能 (Function)       :
 *   EtherCAT 数据报（datagram）10 字节帧头编码。
 *     字段顺序：Cmd(1)｜Idx(1)｜Address(4, 小端)｜Len(2)｜Interrupt(2)，数据后紧跟 WKC(2)。
 *     Len 字低 11 位为数据长度（最大 2047），bit13 为 M（More）标志——后续还有数据报时置位，
 *     从站据此决定是否继续在同一以太网帧内转发。
 *     为什么单独把 M 位拎出来：M 位写错会让最后一个数据报被从站当成"还有后续"而等待，
 *     表现为整帧超时但每个从站单独测都正常，是 EtherCAT 调试里最费时的故障之一。
 *     本件只做帧头字段编码，不做以太网帧封装、不做 WKC 计算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61158 / IEC 61784 系列现场总线类型定义（Type 12 EtherCAT、Type 10 PROFINET、Type 3 PROFIBUS DP、Type 16 Sercos III、CPF 8 CC-Link）与 ETG.1000、PI 规范、CLPA 规范公开字段定义；只取规范常数与字段位宽，不复制第三方实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : Cmd/Idx 为 0..255；Address 为 32 位逻辑/物理/广播地址；Len ≤ 2047
 * 轮次 (Round)          : AUTHOR-R147 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCmd           : INT                    ｜ 命令码 0..255（如 0=APRD 1=APWR 2=APRW）
// [IN  ] nIdx           : INT                    ｜ 数据报索引 0..255
// [IN  ] udAddr         : UDINT                  ｜ 32 位地址（逻辑/物理/配置/广播）
// [IN  ] nDataLen       : INT                    ｜ 数据长度 0..2047
// [IN  ] bMoreFrame     : BOOL                   ｜ M 位：后续还有数据报
// [OUT ] udWord0        : DWORD                  ｜ 帧头字节 0..3（Cmd/Idx/Addr 低 16）
// [OUT ] udWord1        : DWORD                  ｜ 帧头字节 4..7（Addr 高 16/Len）
// [OUT ] wLenField      : WORD                   ｜ 长度字（含 M 位）
// [OUT ] nFrameBytes    : INT                    ｜ 数据报总长 = 10 + 数据 + 2
// [OUT ] bOk            : BOOL                   ｜ 输入在有效域内
// [LOC ] udAddrB        : DWORD                  ｜ 地址位域中间量
// 计算口径 / formula: word0 = Cmd | Idx<<8 | Addr[15:0]<<16 ；word1 = Addr[31:16] | LenField<<16
// 调用示例 / usage:
//   bV := FC_DL_EcatDatagramFrameEncode(nCmd := 2, nIdx := 1, udAddr := 16#1000,
//             nDataLen := 64, bMoreFrame := FALSE,
//             udWord0 => udW0, udWord1 => udW1, wLenField => wL, nFrameBytes => nT, bOk => bOk);
//     // 总长 10+64+2 = 76 字节；长度字 16#0040（M=0）
// 扫描周期 / scan:  每个数据报组帧时一次；建议在通信任务内按周期调用。纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EcatDatagramFrameEncode : BOOL
VAR_INPUT
    nCmd           : INT                   ;  // 命令码 0..255（如 0=APRD 1=APWR 2=APRW） / Command code
    nIdx           : INT                   ;  // 数据报索引 0..255 / Datagram index
    udAddr         : UDINT                 ;  // 32 位地址（逻辑/物理/配置/广播） / 32-bit address field
    nDataLen       : INT                   ;  // 数据长度 0..2047 / Data length in bytes
    bMoreFrame     : BOOL                  ;  // M 位：后续还有数据报 / More flag, another datagram follows
END_VAR
VAR_OUTPUT
    udWord0        : DWORD                 ;  // 帧头字节 0..3（Cmd/Idx/Addr 低 16） / Header bytes zero to three
    udWord1        : DWORD                 ;  // 帧头字节 4..7（Addr 高 16/Len） / Header bytes four to seven
    wLenField      : WORD                  ;  // 长度字（含 M 位） / Length word including the more flag
    nFrameBytes    : INT                   ;  // 数据报总长 = 10 + 数据 + 2 / Datagram total length
    bOk            : BOOL                  ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    udAddrB        : DWORD                 ;  // 地址位域中间量 / Address bit pattern
END_VAR
VAR CONSTANT
    DL_ECAT_LEN_MAX      : INT        := 2047          ;  // 长度字 11 位上界 / Eleven-bit length upper bound
    DL_ECAT_M_BIT        : WORD       := 16#2000       ;  // M 位掩码 / More flag mask
    DL_ECAT_HDR          : INT        := 10            ;  // 数据报头字节数 / Datagram header bytes
    DL_ECAT_WKC          : INT        := 2             ;  // 工作计数器字节数 / Working counter bytes
END_VAR

(* 段 0：出口预置 *)
FC_DL_EcatDatagramFrameEncode := FALSE;
bOk := FALSE;
udWord0 := 16#00000000; udWord1 := 16#00000000;
wLenField := 16#0000; nFrameBytes := 0;
udAddrB := 16#00000000;

(* 段 1：全域闸 *)
IF (nCmd < 0) OR (nCmd > 255) THEN RETURN; END_IF;                        // 命令码越界 / Command out of range
IF (nIdx < 0) OR (nIdx > 255) THEN RETURN; END_IF;                        // 索引越界 / Index out of range
IF (nDataLen < 0) OR (nDataLen > DL_ECAT_LEN_MAX) THEN RETURN; END_IF;    // 长度越界 / Length out of range

(* 段 2：长度字（低 11 位长度 + M 位） *)
wLenField := INT_TO_WORD(nDataLen);                                       // 低 11 位为长度 / Low eleven bits hold the length
IF bMoreFrame THEN
    wLenField := wLenField OR DL_ECAT_M_BIT;                              // 置 M 位 / Set the more flag
END_IF;

(* 段 3：帧头两字（小端：低字节在前） *)
udAddrB := UDINT_TO_DWORD(udAddr);                                        // 地址转位域 / Address to bit pattern
udWord0 := INT_TO_DWORD(nCmd)
           OR SHL(INT_TO_DWORD(nIdx), 8)
           OR SHL(udAddrB AND 16#0000FFFF, 16);                            // 字节 0..3 / Bytes zero to three
udWord1 := (SHR(udAddrB, 16) AND 16#0000FFFF)
           OR SHL(INT_TO_DWORD(WORD_TO_INT(wLenField)), 16);              // 字节 4..7 / Bytes four to seven

(* 段 4：总长（≤2047 时加法在 INT 域内不溢出） *)
nFrameBytes := DL_ECAT_HDR + nDataLen + DL_ECAT_WKC;                      // 10 + data + 2 / Total datagram length
bOk := TRUE;
FC_DL_EcatDatagramFrameEncode := bOk;

END_FUNCTION
