(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusFifoQueueFrameParse
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·Modbus 报文层
 * 功能 (Function)       :
 *                         FIFO 队列读取（0x18）报文长度核算。0x18 是唯一「应答长度与请求无关」的功能码：请求只要
 *                         「FIFO 指针地址 + 要读的寄存器个数」，应答却先给一个 2 字节的字节数、再给 2 字节的 FIFO
 *                         实际条数——条数由从站那边队列里现有多少决定，可能少于请求数。因此主站不能按「请求多少
 *                         就收多少」定接收长度，否则队列不满时永远等不到足够的字节而超时。本件把三种帧长算清：
 *                         请求固定 6 字节，应答 = 5 + 2×实际条数，并给出「队列为空」的判定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         Modbus Application Protocol V1.1b3 第 6.18 节 Read FIFO Queue（请求/应答结构、字节数字段、
 *                         空队列返回 2 级异常的特殊规定）；三种帧长分列为独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与四则运算，
 *                         零厂商私有库；不做物理层收发，只做报文语义与长度/时序计算
 * 接口约定 (Contract)   : 字节数 0~65535，条数 0~31。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nQty      : INT ｜ 请求读取的寄存器个数 1~31
// [IN   ] nByteCnt  : INT ｜ 应答中首部字节数字段（请求帧传 0）
// [IN   ] nFifoCount: INT ｜ 应答中 FIFO 实际条数（请求帧传 0）
// [OUT  ] nReqLen   : INT ｜ 请求 PDU 长度（固定 6）
// [OUT  ] nRespLen  : INT ｜ 应答 PDU 长度 = 5 + 2×实际条数
// [OUT  ] nDataBytes: INT ｜ 数据字节数 = 2×实际条数
// [OUT  ] bEmpty    : BOOL ｜ 队列为空（应回 2 级异常）
// [OUT  ] bConsistent: BOOL ｜ 字节数与条数自洽
// [OUT  ] nLevel    : INT ｜ 0 合法 1 空队列 2 入参非法
// [OUT  ] bBad      : BOOL ｜ 入参非法
// 计算口径 / formula:
//   请求 PDU = 功能码 1 + 指针地址 2 + 个数 2 = 5（不含从站地址与 CRC）→ 帧层再加地址 1
//   应答 PDU = 功能码 1 + 字节数 2 + 条数 2 + 数据 2×N = 5 + 2×N（不含地址与 CRC）
//   bConsistent：字节数 = 2 × 条数 且 条数 ≤ 请求个数
// 调用示例 / usage:
//   nL := FC_DL_ModbusFifoQueueFrameParse(nQty := 8, nByteCnt := 12, nFifoCount := 6,
//           nReqLen => nRq, nRespLen => nRs, nDataBytes => nDb,
//           bEmpty => bEm, bConsistent => bCn, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每收发一帧 0x18 报文时）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 字节一律按 0~255 的 INT/DINT 传递，不引入 STRING，避免编码差异
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusFifoQueueFrameParse : INT
VAR_INPUT
    nQty       : INT;   // 请求个数 [-] / Requested count
    nByteCnt   : INT;   // 应答字节数 [-] / Response byte count
    nFifoCount : INT;   // 应答实际条数 [-] / Actual FIFO count
END_VAR
VAR_OUTPUT
    nReqLen     : INT;   // 请求长度 [-] / Request PDU length
    nRespLen    : INT;   // 应答长度 [-] / Response PDU length
    nDataBytes  : INT;   // 数据字节 [-] / Data bytes
    bEmpty      : BOOL;  // 空队列 [-] / Empty queue
    bConsistent : BOOL;  // 自洽 [-] / Consistent
    nLevel      : INT;   // 等级 / Level
    bBad        : BOOL;  // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_MAXQ : INT := 31;   // 请求上限 [-] / max requested
    DL_HDR  : INT := 5;    // 应答固定头 [-] / response header
    DL_REQ  : INT := 5;    // 请求 PDU 固定长（不含地址与 CRC）[-] / request length
END_VAR

// 段 1｜预置
FC_DL_ModbusFifoQueueFrameParse := 0;
nReqLen := 0;
nRespLen := 0;
nDataBytes := 0;
bEmpty := FALSE;
bConsistent := FALSE;
nLevel := 0;
bBad := FALSE;

// 段 2｜域闸
IF (nQty < 1) OR (nQty > DL_MAXQ) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (nByteCnt < 0) OR (nByteCnt > 255) OR (nFifoCount < 0) OR (nFifoCount > DL_MAXQ) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜请求长度固定（功能码 + 指针地址 2 + 个数 2）
nReqLen := DL_REQ;

// 段 4｜应答长度由实际条数决定，与请求数无关
nDataBytes := 2 * nFifoCount;
nRespLen := DL_HDR + nDataBytes;

// 段 5｜空队列：规范要求回异常码 2（非法数据地址），而不是回 0 条
IF nFifoCount = 0 THEN
    bEmpty := TRUE;
    nLevel := 1;
END_IF;

// 段 6｜自洽检查：字节数须等于 2×条数，且条数不得超过请求
bConsistent := (nByteCnt = nDataBytes) AND (nFifoCount <= nQty);
IF (NOT bConsistent) AND (nLevel = 0) THEN
    nLevel := 1;
END_IF;

FC_DL_ModbusFifoQueueFrameParse := nRespLen;
END_FUNCTION
