(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HostlinkFrameEndCodeMap
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4
 * 功能 (Function)       :
 *   HostLink 响应结束码分级：00 正常、0F FCS 错、10 格式错、11 入口错、13 帧长错、
 *   14 不可执行、15 数据错、18 帧长错、21 不可执行；给出重试策略（不重试/原帧重试/改帧重试）
 *   与是否需上报诊断。
 * 溯源 (Origin)         : 道莅自研 · 依据 OMRON W227 FINS 命令参考、OMRON W342 CS/CJ 通信命令（HostLink）、MELSEC 通信协议参考手册（MC 3E 帧）、Yaskawa MEMOBUS/Modbus 协议手册、Siemens S7 通信（RFC1006/ISO-on-TCP）S7comm 头格式 · W342 第 3 章响应码表
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 未知结束码按 iAction=3（人工介入），不得自动重试
 * 轮次 (Round)          : AUTHOR-R152 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byEnd            : BYTE                       ｜ 结束码
// [OUT ] iSev             : INT                        ｜ 0 正常 1 轻微 2 严重
// [OUT ] iAction          : INT                        ｜ 0 无 1 原帧重试 2 改帧重试 3 人工
// [OUT ] bReport          : BOOL                       ｜ 是否上报诊断
// 计算口径 / formula: endcode -> {severity, action}；action 0 无错 1 原帧重试 2 改帧重试 3 人工
// 调用示例 / usage:
//   (* 结束码 0x0F -> 严重度 2，动作 1 原帧重试，需上报 *)
//   FC_DL_HostlinkFrameEndCodeMap(16#0F, iSev, iAction, bReport);
// 扫描周期 / scan:  每条响应一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关，REAL 单精度足够
// 测试状态 / test:  待执行（仅过静态编译闸与示例联合编译，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HostlinkFrameEndCodeMap : BOOL
VAR_INPUT
    byEnd            : BYTE                      ;  // 结束码 / end code
END_VAR
VAR_OUTPUT
    iSev             : INT                       ;  // 0 正常 1 轻微 2 严重 / severity
    iAction          : INT                       ;  // 0 无 1 原帧重试 2 改帧重试 3 人工 / action
    bReport          : BOOL                      ;  // 是否上报诊断 / report
END_VAR
VAR
    bValid           : BOOL                      ;  // 内部中间标志 / internal flag
    bOK              : BOOL                      ;  // 内部中间标志 / internal flag
END_VAR

iSev := 0;
iAction := 0;
bReport := FALSE;
IF byEnd = 16#00 THEN
    iSev := 0; iAction := 0;
ELSIF byEnd = 16#0F THEN
    iSev := 2; iAction := 1; bReport := TRUE;
ELSIF byEnd = 16#13 THEN
    iSev := 2; iAction := 1; bReport := TRUE;
ELSIF byEnd = 16#10 THEN
    iSev := 1; iAction := 2;
ELSIF byEnd = 16#11 THEN
    iSev := 1; iAction := 2;
ELSIF byEnd = 16#15 THEN
    iSev := 1; iAction := 2;
ELSIF byEnd = 16#14 THEN
    iSev := 2; iAction := 3; bReport := TRUE;
ELSIF byEnd = 16#18 THEN
    iSev := 2; iAction := 3; bReport := TRUE;
ELSIF byEnd = 16#21 THEN
    iSev := 2; iAction := 3; bReport := TRUE;
ELSE
    iSev := 2; iAction := 3; bReport := TRUE;
END_IF;

END_FUNCTION
