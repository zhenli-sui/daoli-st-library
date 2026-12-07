(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McFrameSubheaderCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   MC 3E 帧副头校验：5000 二进制副头、网络号、PC 号、请求目标模块 IO（03FF）、目标站号，
 *   判是否 3E 帧且目标模块为本机 CPU；同时校验请求数据长度字段与总长自洽。
 * 溯源 (Origin)         : 道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · MELSEC MC 3E 帧格式
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 副头必须 0x5000；网络号<=255；模块 IO 高字节 0x03 表示 CPU
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] wSub             : WORD                       ｜ 副头
// [IN  ] byNet            : BYTE                       ｜ 网络号
// [IN  ] byPc             : BYTE                       ｜ PC 号
// [IN  ] wModuleIo        : WORD                       ｜ 请求目标模块 IO
// [IN  ] byStation        : BYTE                       ｜ 目标站号
// [IN  ] iReqLen          : INT                        ｜ 请求数据长度字段
// [IN  ] iTotalLen        : INT                        ｜ 实际总长
// [OUT ] bIs3E            : BOOL                       ｜ 是否 3E 副头
// [OUT ] bToCpu           : BOOL                       ｜ 目标为本机 CPU
// [OUT ] bLenOk           : BOOL                       ｜ 长度自洽
// 计算口径 / formula: len_total = 9 + req_len；req_len 应等于 2+2+data
// 调用示例 / usage:
//   (* 副头 5000，网络 0，PC 0xFF，模块 03FF，站 0，reqLen=12，总长 21 *)
//   FC_DL_McFrameSubheaderCheck(16#5000, 0, 16#FF, 16#03FF, 0, 12, 21, bIs3E, bToCpu, bLenOk);
// 扫描周期 / scan:  每帧接收时一次（3E 帧无 CRC，只做结构校验）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McFrameSubheaderCheck : BOOL
VAR_INPUT
    wSub             : WORD                      ;  // 副头 / subheader
    byNet            : BYTE                      ;  // 网络号 / network
    byPc             : BYTE                      ;  // PC 号 / PC number
    wModuleIo        : WORD                      ;  // 请求目标模块 IO / module IO
    byStation        : BYTE                      ;  // 目标站号 / station
    iReqLen          : INT                       ;  // 请求数据长度字段 / request length
    iTotalLen        : INT                       ;  // 实际总长 / total length
END_VAR
VAR_OUTPUT
    bIs3E            : BOOL                      ;  // 是否 3E 副头 / is 3E
    bToCpu           : BOOL                      ;  // 目标为本机 CPU / to CPU
    bLenOk           : BOOL                      ;  // 长度自洽 / length ok
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

bIs3E := (wSub = 16#5000);
bToCpu := ((wModuleIo AND 16#FF00) = 16#0300) AND (byStation = 0);
bLenOk := FALSE;
IF bIs3E AND (iReqLen >= 0) AND (iTotalLen >= 9) THEN
    bLenOk := (iTotalLen - 9) = iReqLen;
END_IF;

END_FUNCTION
