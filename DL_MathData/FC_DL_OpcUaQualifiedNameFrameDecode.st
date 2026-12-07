(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaQualifiedNameFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·OPC UA 二进制（限定名）
 * 功能 (Function)       : 限定名（QualifiedName）字节推进与空值判定。结构极简——
 *                         2 字节命名空间索引 + 1 个 String——但空值是坑：String 长度为
 *                         -1 表示 null，此时**没有任何数据字节**，只占 4 字节长度前缀。
 *                         若按"长度 = 0"去读，会多读 4 字节并导致后续字段全错；反之把
 *                         null 当空串参与比较，会造成"找不到节点"的假故障（实际显示名
 *                         为 null 而非空字符串，两者在 UA 语义上不同）。
 *                         命名空间索引 0 是 UA 内置命名空间，业务节点索引一般 >=1，
 *                         本件把索引 0 单独标出供上层告警（多半是引用配错）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 3 第 8.3 节
 *                         QualifiedName 定义与 Part 6 第 5.2.2.15 节字符串编码（-1 为 null）；
 *                         null 与空串区分、索引 0 告警为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算。
 * 接口约定 (Contract)   : wNsIdx 命名空间索引，nNameLen 名称数据长度（-1 为 null）。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] wNsIdx   : WORD ｜ 命名空间索引
// [IN   ] nNameLen : DINT ｜ 名称 UTF-8 数据长度，-1 表示 null
// [OUT  ] nTotalBytes: DINT ｜ 总字节数（2 + 4 + 数据）
// [OUT  ] bIsNull  : BOOL ｜ 名称为 null（非空串）
// [OUT  ] bNsZero  : BOOL ｜ 命名空间索引为 0（内置命名空间，业务引用可疑）
// [OUT  ] bBad     : BOOL ｜ 入参非法
// [RET  ] 总字节数 : DINT ｜ 非法时返回 -1
// 计算口径 / formula: null → 2+4；非 null → 2+4+len
// 调用示例 / usage:
//   nN := FC_DL_OpcUaQualifiedNameFrameDecode(wNsIdx := 2, nNameLen := 14,
//           nTotalBytes => nTot, bIsNull => bNl, bNsZero => bZ, bBad => bB);
// 扫描周期 / 事件触发（每次解析 BrowseName/DisplayName 时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；只算长度，不做 UTF-8 合法性校验
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaQualifiedNameFrameDecode : DINT
VAR_INPUT
    wNsIdx   : WORD;   // 命名空间索引 [-] / Namespace index
    nNameLen : DINT;   // 名称长度 [byte] / Name length
END_VAR
VAR_OUTPUT
    nTotalBytes : DINT;   // 总字节数 [byte] / Total bytes
    bIsNull     : BOOL;   // 为 null / Is null
    bNsZero     : BOOL;   // 索引为 0 / Namespace is zero
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_NULL_LEN : DINT := -1;      // null 长度标记 [-] / Null length marker
    DL_MAX_LEN  : DINT := 65535;   // 长度上限 [byte] / Length ceiling
    DL_HDR      : DINT := 6;       // 固定开销 2+4 [byte] / Fixed overhead
END_VAR

// 段 1｜预置
FC_DL_OpcUaQualifiedNameFrameDecode := -1;
nTotalBytes := 0;
bIsNull := FALSE;
bNsZero := FALSE;
bBad := FALSE;

// 段 2｜索引判定（内置命名空间）
IF wNsIdx = 0 THEN
    bNsZero := TRUE;
END_IF;

// 段 3｜null 判定：-1 表示无数据字节，只占长度前缀
IF nNameLen = DL_NULL_LEN THEN
    bIsNull := TRUE;
    nTotalBytes := DL_HDR;
    FC_DL_OpcUaQualifiedNameFrameDecode := nTotalBytes;
    RETURN;
END_IF;

// 段 4｜域闸：既非 null，长度必须落在 0~上限
IF (nNameLen < 0) OR (nNameLen > DL_MAX_LEN) THEN
    bBad := TRUE;   // 小于 -1 或超上限都属编码损坏
    RETURN;
END_IF;

// 段 5｜总长（长度为 0 是合法空串，仍占 4 字节前缀）
nTotalBytes := DL_HDR + nNameLen;
FC_DL_OpcUaQualifiedNameFrameDecode := nTotalBytes;
END_FUNCTION
