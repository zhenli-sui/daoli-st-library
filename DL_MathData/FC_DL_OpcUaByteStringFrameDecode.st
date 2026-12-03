(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaByteStringFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·OPC UA 二进制（字节串）
 * 功能 (Function)       : 字节串（ByteString）长度推进与"截断待续"判定。字节串与字符串
 *                         编码相同（4 字节长度 + 数据，-1 为 null），但语义不同：字节串常用于
 *                         证书、签名、私有结构体，长度可达数 MB，故必须支持**分片接收**——
 *                         声明长度大于当前缓冲余量时不是错误，而是要等后续 TCP 段。
 *                         若上层把这种情况当"坏帧"丢弃，大证书读取会永远失败且看似随机；
 *                         反之若按声明长度直接读缓冲，会越界读到上帧残留数据。
 *                         故本件输出 bPending 明确区分"坏"与"未收全"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6 第 5.2.2.15 节
 *                         ByteString 编码与 Part 6 第 7.1.2 节分块接收规则；
 *                         待续判定与越界防护为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数运算。
 * 接口约定 (Contract)   : 长度单位字节；nDeclaredLen = -1 表示 null。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nDeclaredLen : DINT ｜ 声明的数据长度（-1 为 null）
// [IN   ] nBufAvail    : DINT ｜ 当前缓冲可用于本字段的剩余字节
// [OUT  ] nDataBytes   : DINT ｜ 本字段数据字节（null 时为 0）
// [OUT  ] nTotalBytes  : DINT ｜ 本字段总字节（含 4 字节前缀）
// [OUT  ] bNull        : BOOL ｜ 为 null
// [OUT  ] bPending     : BOOL ｜ 数据未收全，需等待后续分段
// [OUT  ] bBad         : BOOL ｜ 入参非法（长度 < -1 或缓冲为负）
// [RET  ] 总字节数     : DINT ｜ 非法时返回 -1
// 计算口径 / formula: null → 4；否则 4+len；len>缓冲 → 置 bPending 但仍返回所需总长
// 调用示例 / usage:
//   nN := FC_DL_OpcUaByteStringFrameDecode(nDeclaredLen := 1024, nBufAvail := 700,
//           nDataBytes => nDb, nTotalBytes => nTot, bNull => bNl,
//           bPending => bPd, bBad => bB);   // 总长 1028，尚未收全
// 扫描周期 / 事件触发（每次解析字节串字段时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；仅算长度，不做验签与解密
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaByteStringFrameDecode : DINT
VAR_INPUT
    nDeclaredLen : DINT;   // 声明长度 [byte] / Declared length
    nBufAvail    : DINT;   // 缓冲余量 [byte] / Buffer available
END_VAR
VAR_OUTPUT
    nDataBytes  : DINT;   // 数据字节 [byte] / Data bytes
    nTotalBytes : DINT;   // 总字节 [byte] / Total bytes
    bNull       : BOOL;   // 为 null / Is null
    bPending    : BOOL;   // 待续 / Pending more data
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_NULL_LEN : DINT := -1;        // null 标记 [-] / Null marker
    DL_MAX_LEN  : DINT := 4194304;   // 单字段上限 [byte] / Field ceiling
    DL_PREFIX   : DINT := 4;         // 长度前缀 [byte] / Length prefix
END_VAR

// 段 1｜预置
FC_DL_OpcUaByteStringFrameDecode := -1;
nDataBytes := 0;
nTotalBytes := 0;
bNull := FALSE;
bPending := FALSE;
bBad := FALSE;

// 段 2｜域闸：缓冲余量不得为负
IF nBufAvail < 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜null：只有 4 字节前缀，无数据
IF nDeclaredLen = DL_NULL_LEN THEN
    bNull := TRUE;
    nDataBytes := 0;
    nTotalBytes := DL_PREFIX;
    FC_DL_OpcUaByteStringFrameDecode := nTotalBytes;
    RETURN;
END_IF;

// 段 4｜域闸：非 null 时长须落在 0~上限
IF (nDeclaredLen < 0) OR (nDeclaredLen > DL_MAX_LEN) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜截断判定：声明大于缓冲余量（前缀也必须已到齐）
nDataBytes := nDeclaredLen;
nTotalBytes := DL_PREFIX + nDeclaredLen;
IF nTotalBytes > nBufAvail THEN
    bPending := TRUE;   // 不是坏帧，等后续 TCP 段
END_IF;

FC_DL_OpcUaByteStringFrameDecode := nTotalBytes;
END_FUNCTION
