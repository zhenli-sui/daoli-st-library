(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaExtensionObjectFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·OPC UA 二进制（扩展对象）
 * 功能 (Function)       : 扩展对象（ExtensionObject）字节推进。结构为 类型 NodeId +
 *                         1 字节编码标志 + 可选体，编码标志三态是全部关键：
 *                         0 = 无体（TypeId 已足够表达，如枚举型结构），此时**其后没有
 *                         任何长度字段**；1 = 字节串体（4 字节长度 + 数据）；2 = XML 体
 *                         （同样 4 + 数据）。把编码 0 也当作"读 4 字节长度"是解析器
 *                         最常见的错位源——后续字段会整体偏移 4 字节且不报错。
 *                         本件按三态分别推进，输出体字节数与总字节数，供上层指针跳转。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6 第 5.2.2.15 节
 *                         ExtensionObject 编码与编码标志三态定义；三态推进为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算。
 * 接口约定 (Contract)   : nTypeIdBytes 为 TypeId（NodeId）已编码字节数，nBodyLen 为体数据长度。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nTypeIdBytes : DINT ｜ TypeId（NodeId）编码字节数
// [IN   ] byEncoding   : BYTE ｜ 编码标志 0/1/2
// [IN   ] nBodyLen     : DINT ｜ 体数据长度（编码 0 时忽略）
// [OUT  ] nBodyBytes   : DINT ｜ 体区字节数（含长度前缀）
// [OUT  ] nTotalBytes  : DINT ｜ 总字节数（TypeId + 1 + 体区）
// [OUT  ] bNoBody      : BOOL ｜ 编码 0，无体
// [OUT  ] bBad         : BOOL ｜ 入参非法
// [RET  ] 总字节数     : DINT ｜ 非法时返回 -1
// 计算口径 / formula: 编码0 → TypeId+1；编码1/2 → TypeId+1+4+len
// 调用示例 / usage:
//   nN := FC_DL_OpcUaExtensionObjectFrameDecode(nTypeIdBytes := 7, byEncoding := 1,
//           nBodyLen := 24, nBodyBytes => nBb, nTotalBytes => nTot,
//           bNoBody => bNb, bBad => bB);   // 7+1+4+24 = 36
// 扫描周期 / 事件触发（每次遇到变体/结构体字段时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；不解析 XML 体内容，只推进长度
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaExtensionObjectFrameDecode : DINT
VAR_INPUT
    nTypeIdBytes : DINT;   // TypeId 长度 [byte] / TypeId bytes
    byEncoding   : BYTE;   // 编码标志 [-] / Encoding flag
    nBodyLen     : DINT;   // 体数据长度 [byte] / Body data length
END_VAR
VAR_OUTPUT
    nBodyBytes  : DINT;   // 体区字节数 [byte] / Body bytes
    nTotalBytes : DINT;   // 总字节数 [byte] / Total bytes
    bNoBody     : BOOL;   // 无体 / No body
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_MAX_TYPE : DINT := 65535;   // TypeId 长度上限 [byte] / TypeId ceiling
    DL_MAX_BODY : DINT := 1048576; // 体长度上限 [byte] / Body ceiling
END_VAR

// 段 1｜预置
FC_DL_OpcUaExtensionObjectFrameDecode := -1;
nBodyBytes := 0;
nTotalBytes := 0;
bNoBody := FALSE;
bBad := FALSE;

// 段 2｜域闸：TypeId 必须存在（0 字节说明 NodeId 解析失败）
IF (nTypeIdBytes <= 0) OR (nTypeIdBytes > DL_MAX_TYPE) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (byEncoding < 0) OR (byEncoding > 2) THEN
    bBad := TRUE;   // 编码标志只有三态，超出即为保留值/损坏
    RETURN;
END_IF;

// 段 3｜编码 0：无体，其后不跟长度字段
IF byEncoding = 0 THEN
    bNoBody := TRUE;
    nBodyBytes := 0;
    nTotalBytes := nTypeIdBytes + 1;
    FC_DL_OpcUaExtensionObjectFrameDecode := nTotalBytes;
    RETURN;
END_IF;

// 段 4｜编码 1/2：4 字节长度前缀 + 数据
IF (nBodyLen < 0) OR (nBodyLen > DL_MAX_BODY) THEN
    bBad := TRUE;
    RETURN;
END_IF;
nBodyBytes := 4 + nBodyLen;
nTotalBytes := nTypeIdBytes + 1 + nBodyBytes;

FC_DL_OpcUaExtensionObjectFrameDecode := nTotalBytes;
END_FUNCTION
