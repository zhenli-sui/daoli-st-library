(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaChunkFrameSplit
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式
 * 功能 (Function)       : 把一条超长消息切成块的"分块账本"：给定总长、单块上限、块序号，
 *                         算出本块的起偏移、块长、是否末块、块类型字节。OPC UA
 *                         的块类型是 'C'（中间）/'F'（末块）/'A'（中止），末块必须
 *                         恰好携带剩余字节——早一块标 F，剩余字节无处可去；晚一块
 *                         标 F，对端一直等。现场表现为"大数据量读超时，小数据量正常"。
 *                         另附总量超上限与块序越界的显式判定，不做静默截断。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6（1.05）§6.7.2
 *                         Chunk 结构与 ChunkType 定义独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : nMaxChunk 含 8 字节消息头 + 分块头，故可用净荷更小；本件
 *                         按净荷口径计（调用方已扣除头部）。块序从 0 起。bOverrun
 *                         表示总长超过本端允许的最大消息尺寸。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nTotalBytes : DINT｜ 消息总净荷字节数
// [IN   ] nMaxChunk   : INT ｜ 单块净荷上限（>0）
// [IN   ] nChunkIndex : INT ｜ 块序号，从 0 起
// [IN   ] nMaxMessage : DINT｜ 本端允许的最大消息总长
// [OUT  ] nOffset     : DINT｜ 本块起始偏移
// [OUT  ] nChunkLen   : INT ｜ 本块净荷长度
// [OUT  ] nChunkCount : INT ｜ 总块数
// [OUT  ] bFinal      : BOOL｜ 本块为末块（'F'）
// [OUT  ] nChunkType  : BYTE｜ 67='C' / 70='F'
// [OUT  ] bOverrun    : BOOL｜ 总长超上限或参数非法
// [OUT  ] bBadIndex   : BOOL｜ 块序越界
// [RET  ] 本块长度    : INT
// 计算口径 / formula: count = ceil(total/max)；offset = idx*max；len = min(max, total-offset)
// 调用示例 / usage: n := FC_DL_OpcUaChunkFrameSplit(nTotalBytes := 5000, nMaxChunk := 1024,
//   nChunkIndex := 4, nMaxMessage := 65536, nOffset => nOff, nChunkLen => nLen,
//   nChunkCount => nCnt, bFinal => bF, nChunkType => bTp, bOverrun => bOv, bBadIndex => bBx);
// 扫描周期 / scan:  FUNCTION 无状态；发送前逐块调用
// 运行环境 / env:   IEC 61131-3 标准 ST；仅整数运算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaChunkFrameSplit : INT
VAR_INPUT
    nTotalBytes : DINT;
    nMaxChunk   : INT;
    nChunkIndex : INT;
    nMaxMessage : DINT;
END_VAR
VAR_OUTPUT
    nOffset     : DINT;
    nChunkLen   : INT;
    nChunkCount : INT;
    bFinal      : BOOL;
    nChunkType  : BYTE;
    bOverrun    : BOOL;
    bBadIndex   : BOOL;
END_VAR
VAR
    nRest : DINT;
    nCnt  : DINT;
END_VAR

FC_DL_OpcUaChunkFrameSplit := 0;
nOffset := 0;
nChunkLen := 0;
nChunkCount := 0;
bFinal := FALSE;
nChunkType := 67;
bOverrun := FALSE;
bBadIndex := FALSE;

IF (nMaxChunk <= 0) OR (nTotalBytes <= 0) OR (nChunkIndex < 0) OR (nMaxMessage <= 0) THEN
    bOverrun := TRUE;
    RETURN;
END_IF;

IF nTotalBytes > nMaxMessage THEN
    bOverrun := TRUE;
    RETURN;
END_IF;

// 块数向上取整（避免整数除法截断少算一块）
nCnt := nTotalBytes / nMaxChunk;
IF (nCnt * nMaxChunk) < nTotalBytes THEN
    nCnt := nCnt + 1;
END_IF;
nChunkCount := DINT_TO_INT(nCnt);

IF nChunkIndex >= nChunkCount THEN
    bBadIndex := TRUE;
    RETURN;
END_IF;

nOffset := DINT_TO_INT(nChunkIndex) * nMaxChunk;
nRest := nTotalBytes - nOffset;
IF nRest > nMaxChunk THEN
    nChunkLen := nMaxChunk;
    bFinal := FALSE;
    nChunkType := 67;
ELSE
    nChunkLen := DINT_TO_INT(nRest);
    bFinal := TRUE;
    nChunkType := 70;
END_IF;

FC_DL_OpcUaChunkFrameSplit := nChunkLen;
END_FUNCTION
