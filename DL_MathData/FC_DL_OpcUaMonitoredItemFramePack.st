(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaMonitoredItemFramePack
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·OPC UA 二进制（监控项通知）
 * 功能 (Function)       : 监控项通知（MonitoredItemNotification）字节预算。结构为
 *                         4 字节客户端句柄 + 1 字节 DataValue 编码掩码 + 按掩码可选的四类
 *                         附加字段。掩码六位各有含义：值、状态码、源时间戳、服务端时间戳、
 *                         源皮秒、服务端皮秒。**皮秒字段只有 2 字节**，与时间戳的 8 字节
 *                         不同——按 8 字节算会多算 12 字节/条，1 万点订阅就是 120KB 的
 *                         分配误差，表现为"缓冲区总是差一点"。故本件按位逐项累加，
 *                         并输出有效字段数供上层核对，掩码保留位（高 2 位）置位判坏。
 *                         客户端句柄必须原样回传：它是订阅端唯一能对上变量的钥匙，
 *                         本件只校验其非零（句柄 0 在 UA 中保留为无效）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 4 第 7.21 节
 *                         MonitoredItemNotification 与 Part 6 第 5.2.2.17 节 DataValue
 *                         编码掩码位定义（含 2 字节皮秒字段）；逐位累加为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；BYTE 位测试。
 * 接口约定 (Contract)   : nValueBytes 为值域已编码字节数（掩码未置值位时忽略）。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] dwClientHandle : DWORD ｜ 客户端句柄（非 0）
// [IN   ] byDvMask      : BYTE ｜ DataValue 掩码（bit0 值 bit1 状态 bit2 源时 bit3 服务端时
//                                    bit4 源皮秒 bit5 服务端皮秒）
// [IN   ] nValueBytes   : DINT ｜ 值域编码字节数
// [OUT  ] nTotalBytes   : DINT ｜ 本条通知总字节
// [OUT  ] nFieldCnt     : INT  ｜ 有效附加字段数（0~6）
// [OUT  ] bHasStatus    : BOOL ｜ 带状态码
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 总字节数      : DINT ｜ 非法时返回 -1
// 计算口径 / formula: 4+1 + 值(nValueBytes, 若置位) + 状态4 + 源时8 + 服务端时8 + 皮秒2×2
// 调用示例 / usage:
//   nB := FC_DL_OpcUaMonitoredItemFramePack(dwClientHandle := 1001, byDvMask := 16#0F,
//           nValueBytes := 8, nTotalBytes => nTot, nFieldCnt => nFc,
//           bHasStatus => bSt, bBad => bB);   // 5+8+4+8+8 = 33
// 扫描周期 / 事件触发（每次组/解析监控项通知时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；只算长度，不解析值域内容
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaMonitoredItemFramePack : DINT
VAR_INPUT
    dwClientHandle : DWORD;   // 客户端句柄 [-] / Client handle
    byDvMask       : BYTE;    // 掩码 [-] / DataValue mask
    nValueBytes    : DINT;    // 值字节 [byte] / Value bytes
END_VAR
VAR_OUTPUT
    nTotalBytes : DINT;   // 总字节 [byte] / Total bytes
    nFieldCnt   : INT;    // 字段数 [-] / Field count
    bHasStatus  : BOOL;   // 带状态 / Has status code
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_B_HANDLE : DINT := 4;   // 句柄 [byte] / Handle bytes
    DL_B_MASK   : DINT := 1;   // 掩码 [byte] / Mask byte
    DL_B_STATUS : DINT := 4;   // 状态码 [byte] / Status bytes
    DL_B_TS     : DINT := 8;   // 时间戳 [byte] / Timestamp bytes
    DL_B_PICO   : DINT := 2;   // 皮秒 [byte] / Picoseconds bytes
    DL_RESERVED : BYTE := 16#C0;  // 保留位 / Reserved bits
END_VAR

// 段 1｜预置
FC_DL_OpcUaMonitoredItemFramePack := -1;
nTotalBytes := 0;
nFieldCnt := 0;
bHasStatus := FALSE;
bBad := FALSE;

// 段 2｜域闸：句柄为 0 属无效订阅项（UA 保留）；保留位被置说明编码损坏
IF dwClientHandle = 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (byDvMask AND DL_RESERVED) <> 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF nValueBytes < 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜逐位累加（皮秒 2 字节，切不可当时间戳算 8）
nTotalBytes := DL_B_HANDLE + DL_B_MASK;
IF (byDvMask AND 16#01) <> 0 THEN
    nTotalBytes := nTotalBytes + nValueBytes;
    nFieldCnt := nFieldCnt + 1;
END_IF;
IF (byDvMask AND 16#02) <> 0 THEN
    nTotalBytes := nTotalBytes + DL_B_STATUS;
    nFieldCnt := nFieldCnt + 1;
    bHasStatus := TRUE;
END_IF;
IF (byDvMask AND 16#04) <> 0 THEN
    nTotalBytes := nTotalBytes + DL_B_TS;
    nFieldCnt := nFieldCnt + 1;
END_IF;
IF (byDvMask AND 16#08) <> 0 THEN
    nTotalBytes := nTotalBytes + DL_B_TS;
    nFieldCnt := nFieldCnt + 1;
END_IF;
IF (byDvMask AND 16#10) <> 0 THEN
    nTotalBytes := nTotalBytes + DL_B_PICO;
    nFieldCnt := nFieldCnt + 1;
END_IF;
IF (byDvMask AND 16#20) <> 0 THEN
    nTotalBytes := nTotalBytes + DL_B_PICO;
    nFieldCnt := nFieldCnt + 1;
END_IF;

FC_DL_OpcUaMonitoredItemFramePack := nTotalBytes;
END_FUNCTION
