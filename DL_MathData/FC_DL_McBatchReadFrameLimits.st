(*==============================================================================
 * 组件名称 (Component)  : FC_DL_McBatchReadFrameLimits
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   MC 批量读（0401）点数上限校验：子命令 0000 按字最多 960 字、0001 按位最多 7168 点，
 *   由请求点数与子命令算出应答数据字节数，判是否需拆帧及拆分帧数。
 * 溯源 (Origin)         : 道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · MELSEC MC 0401 批量读限制
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 点数按 1 起计；超限时返回建议拆帧数 ceil(n/limit)
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] iSubCmd          : INT                        ｜ 子命令 0 字 / 1 位
// [IN  ] iPoints          : INT                        ｜ 请求点数
// [OUT ] iLimit           : INT                        ｜ 本子命令上限
// [OUT ] iBytes           : INT                        ｜ 应答数据字节数
// [OUT ] iFrames          : INT                        ｜ 所需帧数
// [OUT ] bSplit           : BOOL                       ｜ 是否需拆帧
// 计算口径 / formula: bytes = n*2（字）或 ceil(n/2)（位）；frames=ceil(n/limit)
// 调用示例 / usage:
//   (* 按字 1000 点 -> 超 960，需 2 帧，应答数据 2000 字节 *)
//   FC_DL_McBatchReadFrameLimits(0, 1000, iLimit, iBytes, iFrames, bSplit);
// 扫描周期 / scan:  组帧前一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_McBatchReadFrameLimits : BOOL
VAR_INPUT
    iSubCmd          : INT                       ;  // 子命令 0 字 / 1 位 / sub command
    iPoints          : INT                       ;  // 请求点数 / points
END_VAR
VAR_OUTPUT
    iLimit           : INT                       ;  // 本子命令上限 / limit
    iBytes           : INT                       ;  // 应答数据字节数 / data bytes
    iFrames          : INT                       ;  // 所需帧数 / frames
    bSplit           : BOOL                      ;  // 是否需拆帧 / need split
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

iLimit := 960;
IF iSubCmd = 1 THEN
    iLimit := 7168;
END_IF;
iBytes := 0;
iFrames := 0;
bSplit := FALSE;
IF iPoints > 0 THEN
    IF iSubCmd = 1 THEN
        iBytes := (iPoints + 1) / 2;
    ELSE
        iBytes := iPoints * 2;
    END_IF;
    iFrames := (iPoints + iLimit - 1) / iLimit;
    bSplit := iPoints > iLimit;
END_IF;

END_FUNCTION
