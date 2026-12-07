(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaReadReqFrameBuild
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·OPC UA 二进制（读请求）
 * 功能 (Function)       : 读请求（ReadRequest）参数区布局核算与合法性校验。参数区三件：
 *                         8 字节双精度 MaxAge、4 字节 TimestampsToReturn 枚举、
 *                         4 字节节点个数。三个坑：① MaxAge 是 **Double 8 字节**，不是
 *                         毫秒整数——按 4 字节写会让后续枚举整体错位 4 字节；② 枚举值
 *                         只有 0~4（0 源时间、1 服务端时间、2 两者、3 都不要、4 无效），
 *                         传 4 会被服务端直接拒（Bad_TimestampsToReturnInvalid）；
 *                         ③ 节点个数是 Int32 而非 UInt32，负数在协议层非法。
 *                         MaxAge = -1 是合法特例，表示"取缓存不刷新"，不可当非法值拦。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 4 第 5.10.2 节
 *                         ReadRequest 结构与 TimestampsToReturn 枚举定义、Part 6 第 5.2.2.6 节；
 *                         三态校验与长度预算为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与实数比较。
 * 接口约定 (Contract)   : MaxAge 单位 ms（-1 表示不限）；nNodeBytes 为单节点 ReadValueId 编码长度。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rMaxAgeMs  : REAL ｜ 最大时延 ms（-1 表示取缓存不刷新）
// [IN   ] nTsMode    : INT  ｜ 时间戳模式 0~3（4 为无效枚举）
// [IN   ] nNodes     : INT  ｜ 待读节点个数（>0）
// [IN   ] nNodeBytes : DINT ｜ 单节点编码字节数
// [OUT  ] nTotalBytes: DINT ｜ 参数区总字节（8+4+4+节点区）
// [OUT  ] bCacheOnly : BOOL ｜ MaxAge=-1，仅取缓存
// [OUT  ] nTsValid   : INT  ｜ 规范化后的时间戳模式（非法时为 -1）
// [OUT  ] bBad       : BOOL ｜ 入参非法
// [RET  ] 参数区字节 : DINT ｜ 非法时返回 -1
// 计算口径 / formula: 总长=8+4+4+nNodes×nNodeBytes
// 调用示例 / usage:
//   nB := FC_DL_OpcUaReadReqFrameBuild(rMaxAgeMs := 500.0, nTsMode := 2,
//           nNodes := 8, nNodeBytes := 22, nTotalBytes => nTot,
//           bCacheOnly => bC, nTsValid => nTs, bBad => bB);   // 16+176 = 192
// 扫描周期 / 事件触发（每次组读请求前调用一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；只算参数区，不含请求头（RequestHeader）
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaReadReqFrameBuild : DINT
VAR_INPUT
    rMaxAgeMs  : REAL;   // 最大时延 [ms] / Max age [ms]
    nTsMode    : INT;    // 时间戳模式 [-] / Timestamps to return
    nNodes     : INT;    // 节点个数 [个] / Node count
    nNodeBytes : DINT;   // 单节点字节 [byte] / Bytes per node
END_VAR
VAR_OUTPUT
    nTotalBytes : DINT;   // 参数区字节 [byte] / Parameter bytes
    bCacheOnly  : BOOL;   // 仅缓存 / Cache only
    nTsValid    : INT;    // 归一模式 [-] / Normalised mode
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_B_MAXAGE : DINT := 8;      // Double [byte] / Double bytes
    DL_B_TS     : DINT := 4;      // 枚举 [byte] / Enum bytes
    DL_B_CNT    : DINT := 4;      // 计数 [byte] / Count bytes
    DL_MAX_NODE : INT := 4096;    // 节点上限 [个] / Node ceiling
    DL_MAX_NBYT : DINT := 1048576; // 单节点上限 [byte] / Per-node ceiling
    DL_AGE_FREE : REAL := -1.0;   // 不限时延标记 [-] / Unbounded marker
END_VAR

// 段 1｜预置
FC_DL_OpcUaReadReqFrameBuild := -1;
nTotalBytes := 0;
bCacheOnly := FALSE;
nTsValid := -1;
bBad := FALSE;

// 段 2｜时延合法性：-1 为特例，其余须 >=0
IF rMaxAgeMs = DL_AGE_FREE THEN
    bCacheOnly := TRUE;
ELSIF rMaxAgeMs < 0.0 THEN
    bBad := TRUE;   // -0.5 之类既非不限也非有效时延
    RETURN;
END_IF;

// 段 3｜时间戳枚举：只有 0~3 有效，4 是协议里显式的"无效"值
IF (nTsMode < 0) OR (nTsMode > 3) THEN
    nTsValid := -1;
    bBad := TRUE;
    RETURN;
END_IF;
nTsValid := nTsMode;

// 段 4｜节点数与单节点长度
IF (nNodes <= 0) OR (nNodes > DL_MAX_NODE) THEN
    bBad := TRUE;   // 空读无意义；超上限须分批
    RETURN;
END_IF;
IF (nNodeBytes <= 0) OR (nNodeBytes > DL_MAX_NBYT) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜参数区长度
nTotalBytes := DL_B_MAXAGE + DL_B_TS + DL_B_CNT + INT_TO_DINT(nNodes) * nNodeBytes;

FC_DL_OpcUaReadReqFrameBuild := nTotalBytes;
END_FUNCTION
