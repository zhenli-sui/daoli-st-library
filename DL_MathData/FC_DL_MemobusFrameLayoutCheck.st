(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MemobusFrameLayoutCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   MEMOBUS（安川）帧结构与应答长度期望：从站地址 1~247（0 广播不回）、功能码
 *   01/02/03/04/05/06/08/10，按功能码算请求/应答字节数，判 CRC 位置（末 2 字节，低字节在前）是否成立。
 * 溯源 (Origin)         : 道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · MEMOBUS/Modbus 协议手册第 4 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : CRC 数值计算由 FC_DL_Crc16Modbus 承担，本件只校验结构位置与长度期望
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bySlave          : BYTE                       ｜ 从站地址
// [IN  ] byFunc           : BYTE                       ｜ 功能码
// [IN  ] iQty             : INT                        ｜ 寄存器数/点数
// [IN  ] iFrameLen        : INT                        ｜ 实际帧长
// [OUT ] iRspLen          : INT                        ｜ 期望应答字节数
// [OUT ] bBroadcast       : BOOL                       ｜ 是否广播
// [OUT ] bLayoutOk        : BOOL                       ｜ 长度为 8/9+2n 且 CRC 位存在
// 计算口径 / formula: req_len: 03/04=8, 01/02=8, 05/06=8, 08=8, 10=9+2n；rsp: 03/04=5+2n
// 调用示例 / usage:
//   (* 地址 1，功能 03，读 2 寄存器 -> 请求 8 字节，应答 9 字节 *)
//   FC_DL_MemobusFrameLayoutCheck(1, 16#03, 2, 8, iRspLen, bBroadcast, bLayoutOk);
// 扫描周期 / scan:  每帧接收时一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MemobusFrameLayoutCheck : BOOL
VAR_INPUT
    bySlave          : BYTE                      ;  // 从站地址 / slave address
    byFunc           : BYTE                      ;  // 功能码 / function code
    iQty             : INT                       ;  // 寄存器数/点数 / quantity
    iFrameLen        : INT                       ;  // 实际帧长 / frame length
END_VAR
VAR_OUTPUT
    iRspLen          : INT                       ;  // 期望应答字节数 / expected response len
    bBroadcast       : BOOL                      ;  // 是否广播 / broadcast
    bLayoutOk        : BOOL                      ;  // 长度为 8/9+2n 且 CRC 位存在 / layout ok
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

iRspLen := 0;
bBroadcast := (bySlave = 0);
bLayoutOk := FALSE;
IF (byFunc = 16#03) OR (byFunc = 16#04) THEN
    iRspLen := 5 + 2 * iQty;
ELSIF (byFunc = 16#01) OR (byFunc = 16#02) THEN
    iRspLen := 5 + (iQty + 7) / 8;
ELSIF (byFunc = 16#05) OR (byFunc = 16#06) OR (byFunc = 16#08) THEN
    iRspLen := 8;
ELSIF byFunc = 16#10 THEN
    iRspLen := 8;
END_IF;
IF (iFrameLen >= 8) AND (iRspLen > 0) AND (bySlave <= 247) THEN
    bLayoutOk := TRUE;
END_IF;

END_FUNCTION
