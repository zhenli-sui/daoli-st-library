(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaExpandedNodeIdFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·OPC UA 二进制（扩展 NodeId）
 * 功能 (Function)       : 扩展 NodeId 的编码掩码解析与字节长度推进。与普通 NodeId 的区别
 *                         全部在两个标志位上：bit6 表示带命名空间 URI、bit7 表示带服务端
 *                         索引，两者均为可选尾巴，且**位于标识体之后**。若只按普通 NodeId
 *                         解析，遇到带 URI 的节点会少读 4+N 字节，后续所有字段整体错位——
 *                         这是 OPC UA 解析器最常见的静默错误：不报错，只是读到垃圾值。
 *                         本件按"掩码→标识体长度→可选尾巴"三步推进，输出总字节数供上层
 *                         指针跳转，不返回内容（内容类型不定，由各类型专用件处理）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6 表 15（NodeId
 *                         EncodingMask 位定义）与表 16（各标识类型长度）；三步推进为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；BYTE 位测试。
 * 接口约定 (Contract)   : 长度单位均为字节，nIdLen/nUriLen 为字符串或字节串的数据长度。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] byMask   : BYTE ｜ 编码掩码（低 4 位标识类型，bit6 URI，bit7 服务端索引）
// [IN   ] nIdLen   : DINT ｜ 字符串/字节串型标识的数据长度（其他类型忽略）
// [IN   ] nUriLen  : DINT ｜ 命名空间 URI 字符串长度（无 URI 时忽略）
// [OUT  ] nIdType  : INT  ｜ 0 两字节 1 四字节 2 数值 3 字符串 4 GUID 5 字节串
// [OUT  ] bHasNsUri: BOOL ｜ 带命名空间 URI
// [OUT  ] bHasSrvIdx:BOOL ｜ 带服务端索引
// [OUT  ] nTotalBytes: DINT ｜ 含掩码的总字节数
// [OUT  ] bBad     : BOOL ｜ 入参非法（类型码 >5 或长度为负）
// [RET  ] 总字节数 : DINT ｜ 非法时返回 -1
// 计算口径 / formula: 总长=1+标识体+(URI?4+len:0)+(服务端?4:0)；标识体按类型查表
// 调用示例 / usage:
//   nN := FC_DL_OpcUaExpandedNodeIdFrameDecode(byMask := 16#43, nIdLen := 12,
//           nUriLen := 0, nIdType => nT, bHasNsUri => bU, bHasSrvIdx => bS,
//           nTotalBytes => nTot, bBad => bB);   // 字符串型，带 URI，共 19 字节
// 扫描周期 / 事件触发（每次解析 NodeId 字段时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；只算长度，不校验 URI 内容是否可解析
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaExpandedNodeIdFrameDecode : DINT
VAR_INPUT
    byMask  : BYTE;   // 编码掩码 / Encoding mask
    nIdLen  : DINT;   // 标识数据长度 [byte] / Identifier data length
    nUriLen : DINT;   // URI 长度 [byte] / Namespace URI length
END_VAR
VAR_OUTPUT
    nIdType     : INT;    // 标识类型 / Identifier type
    bHasNsUri   : BOOL;   // 带 URI / Has namespace URI
    bHasSrvIdx  : BOOL;   // 带服务端索引 / Has server index
    nTotalBytes : DINT;   // 总字节数 [byte] / Total bytes
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    nBody : DINT;   // 标识体长度 [byte] / Identifier body length
END_VAR
VAR CONSTANT
    DL_MASK_TYPE : BYTE := 16#0F;   // 类型位掩码 / Type mask
    DL_MASK_NS   : BYTE := 16#40;   // URI 标志位 / Namespace URI flag
    DL_MASK_SRV  : BYTE := 16#80;   // 服务端标志位 / Server index flag
    DL_MAX_ID    : DINT := 65535;   // 标识长度上限 [byte] / Identifier length ceiling
END_VAR

// 段 1｜预置
FC_DL_OpcUaExpandedNodeIdFrameDecode := -1;
nIdType := 0;
bHasNsUri := FALSE;
bHasSrvIdx := FALSE;
nTotalBytes := 0;
bBad := FALSE;
nBody := 0;

// 段 2｜掩码解析
nIdType := BYTE_TO_INT(byMask AND DL_MASK_TYPE);
IF (byMask AND DL_MASK_NS) <> 0 THEN
    bHasNsUri := TRUE;
END_IF;
IF (byMask AND DL_MASK_SRV) <> 0 THEN
    bHasSrvIdx := TRUE;
END_IF;

// 段 3｜域闸：类型码只 0~5；两个长度不得为负或越界
IF (nIdType < 0) OR (nIdType > 5) THEN
    bBad := TRUE;   // 保留类型，不予猜测
    RETURN;
END_IF;
IF (nIdLen < 0) OR (nIdLen > DL_MAX_ID) OR (nUriLen < 0) OR (nUriLen > DL_MAX_ID) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜按标识类型算体长（两字节型命名空间隐含为 0，故不带 ns 字段）
CASE nIdType OF
    0:   // TwoByte：1 字节标识
        nBody := 1;
    1:   // FourByte：ns(1) + 标识(2)
        nBody := 3;
    2:   // Numeric：ns(2) + 标识(4)
        nBody := 6;
    3:   // String：ns(2) + 长度前缀(4) + 数据
        nBody := 6 + nIdLen;
    4:   // Guid：ns(2) + 16 字节
        nBody := 18;
    5:   // ByteString：ns(2) + 长度前缀(4) + 数据
        nBody := 6 + nIdLen;
ELSE
    bBad := TRUE;
    RETURN;
END_CASE;

// 段 5｜可选尾巴：URI 是 String（4 字节长度 + 数据），服务端索引是 UInt32
nTotalBytes := 1 + nBody;
IF bHasNsUri THEN
    nTotalBytes := nTotalBytes + 4 + nUriLen;
END_IF;
IF bHasSrvIdx THEN
    nTotalBytes := nTotalBytes + 4;
END_IF;

FC_DL_OpcUaExpandedNodeIdFrameDecode := nTotalBytes;
END_FUNCTION
