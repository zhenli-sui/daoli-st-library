(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaStatusCodeFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式
 * 功能 (Function)       : 拆 OPC UA StatusCode 的 32 位字段：bit30-31 严重度
 *                         （0 好 / 1 不确定 / 2 坏 / 3 保留）、bit28-29 保留位、
 *                         bit16-27 信息位（只对 Good 有意义）、bit0-15 子码。
 *                         现场最常见的错是把整个 32 位当报警号显示，于是
 *                         16#80340000 和 16#00340000 被当成两个不同故障——它们
 *                         是同一个子码的不同严重度，处置动作完全不同。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 4 §7.34 StatusCode
 *                         位域定义与 Part 6 §5.1.5 独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 严重度为 2 或 3 时 bBad 置位（3 按"未定义坏"处理，不可当
 *                         好消息）；nSubCode 只取低 16 位，不含信息位。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] dwStatus  : DWORD｜ 原始 StatusCode
// [OUT  ] nSeverity : INT  ｜ 0 好 1 不确定 2 坏 3 保留（按坏处理）
// [OUT  ] nInfoBits : INT  ｜ 信息位 bit16..27
// [OUT  ] nSubCode  : INT  ｜ 子码 bit0..15
// [OUT  ] bReserved : BOOL ｜ 保留位 bit28..29 非零（对端实现可疑）
// [OUT  ] bGood     : BOOL ｜ 严格 Good 且无保留位
// [OUT  ] bBad      : BOOL ｜ 严重度 ≥2
// [RET  ] 严重度    : INT
// 计算口径 / formula: severity = (dw >> 30) & 3；info = (dw >> 16) & 16#0FFF；sub = dw & 16#FFFF
// 调用示例 / usage: n := FC_DL_OpcUaStatusCodeFrameDecode(dwStatus := 16#80340000,
//   nSeverity => nSev, nInfoBits => nInfo, nSubCode => nSub, bReserved => bRsv,
//   bGood => bOk, bBad => bNg);
//   IF bNg THEN 按 nSub 查故障字典 END_IF
// 扫描周期 / scan:  FUNCTION 无状态；每次响应解析后调用
// 运行环境 / env:   IEC 61131-3 标准 ST；仅位运算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaStatusCodeFrameDecode : INT
VAR_INPUT
    dwStatus : DWORD;
END_VAR
VAR_OUTPUT
    nSeverity : INT;
    nInfoBits : INT;
    nSubCode  : INT;
    bReserved : BOOL;
    bGood     : BOOL;
    bBad      : BOOL;
END_VAR

nSeverity := DWORD_TO_INT(SHR(dwStatus, 30) AND 16#0003);
nInfoBits := DWORD_TO_INT(SHR(dwStatus, 16) AND 16#0FFF);
nSubCode := DWORD_TO_INT(dwStatus AND 16#FFFF);
bReserved := (SHR(dwStatus, 28) AND 16#0003) <> 0;
bGood := (nSeverity = 0) AND NOT bReserved;
bBad := nSeverity >= 2;

FC_DL_OpcUaStatusCodeFrameDecode := nSeverity;
END_FUNCTION
