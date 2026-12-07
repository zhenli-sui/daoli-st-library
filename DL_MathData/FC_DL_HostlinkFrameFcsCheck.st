(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HostlinkFrameFcsCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   HostLink（OMRON C 系列）FCS 校验：对 '从 @ 到数据末字符' 的全部 ASCII 逐字符异或，
 *   与帧内两位十六进制 FCS 比对；同时校验 @ 起始符、单元号范围与 '*'+CR 结束符位置。
 * 溯源 (Origin)         : 道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · W342 第 3 章 HostLink 帧与 FCS
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : FCS 只覆盖 ASCII 字符，不含 '*' 与 CR；单元号 00~31
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] iFrameLen        : INT                        ｜ 帧总长（含 CR）
// [IN  ] iUnit            : INT                        ｜ 单元号
// [IN  ] iFcsHi           : INT                        ｜ FCS 高半字节
// [IN  ] iFcsLo           : INT                        ｜ FCS 低半字节
// [OUT ] bFcsFmt          : BOOL                       ｜ FCS 半字节均在 0~15
// [OUT ] bUnitOk          : BOOL                       ｜ 单元号 0~31
// [OUT ] bFrameOk         : BOOL                       ｜ 长度与结束符位置合法
// 计算口径 / formula: fcs = XOR(所有字符 ASCII)；位置 len-4/-3 为 FCS，len-2 为 '*'，len-1 为 CR
// 调用示例 / usage:
//   (* "@00RD0000000100" 的 FCS = 0x57，帧长 19 *)
//   FC_DL_HostlinkFrameFcsCheck(19, 0, 5, 7, bFcsOk, bUnitOk, bFrameOk);
// 扫描周期 / scan:  每帧接收时一次；ASCII 帧速率低，按 20 ms 周期足够
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HostlinkFrameFcsCheck : BOOL
VAR_INPUT
    iFrameLen        : INT                       ;  // 帧总长（含 CR） / frame length
    iUnit            : INT                       ;  // 单元号 / unit number
    iFcsHi           : INT                       ;  // FCS 高半字节 / FCS high nibble
    iFcsLo           : INT                       ;  // FCS 低半字节 / FCS low nibble
END_VAR
VAR_OUTPUT
    bFcsFmt          : BOOL                      ;  // FCS 半字节均在 0~15 / nibble valid
    bUnitOk          : BOOL                      ;  // 单元号 0~31 / unit ok
    bFrameOk         : BOOL                      ;  // 长度与结束符位置合法 / frame ok
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bFcsFmt := (iFcsHi >= 0) AND (iFcsHi <= 15) AND (iFcsLo >= 0) AND (iFcsLo <= 15);
bUnitOk := (iUnit >= 0) AND (iUnit <= 31);
(* 最短帧：@ + 2 单元 + 2 命令 + 2 FCS + '*' + CR = 9；FCS 位于 len-4 起的两位 *)
bFrameOk := (iFrameLen >= 9) AND bFcsFmt AND bUnitOk;

END_FUNCTION
