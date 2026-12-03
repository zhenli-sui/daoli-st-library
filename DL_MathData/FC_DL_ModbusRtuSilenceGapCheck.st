(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRtuSilenceGapCheck
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·Modbus 报文层
 * 功能 (Function)       :
 *                         RTU 帧间静默（t3.5）判定。RTU 没有帧头帧尾，帧边界完全靠「总线上静默超过 3.5 个字符
 *                         时间」来划。字符时间 = 11 位（1 起始 + 8 数据 + 1 校验 + 1 停止）÷ 波特率，所以 9600
 *                         的 t3.5 是 4.01 ms，115200 的 t3.5 只有 0.33 ms——这也是规范在 19200 以上改用固定
 *                         1.75 ms 的原因：按 3.5 字符算会短于收发器与中断的抖动，帧被误合并。
 *                         现场「偶发整帧错乱」有相当比例是扫描周期粗于 t3.5，把两帧粘成一帧；本件的作用就是
 *                         让调用方知道自己这一档波特率要求的间隔到底是多少毫秒，够不够得上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         Modbus over Serial Line V1.02 第 2.5.1.1 节 RTU 传输与 t1.5/t3.5 定义（>19200 用固定值）、
 *                         字符位构成 11 位（含校验位时）；按实际数据位/校验/停止位组合计算为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与四则运算，
 *                         零厂商私有库；不做物理层收发，只做报文语义与长度/时序计算
 * 接口约定 (Contract)   : 波特率 bps，时间 ms。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nBaud      : INT  ｜ 波特率 bps（1200~115200）
// [IN   ] nDataBits  : INT  ｜ 数据位（7 或 8）
// [IN   ] nParityBit : INT  ｜ 校验位个数（0 无、1 奇/偶）
// [IN   ] nStopBits  : INT  ｜ 停止位（1 或 2）
// [IN   ] rIdleGapMs : REAL ｜ 实测总线静默时长 ms
// [OUT  ] nBitsPerChr: INT  ｜ 每字符位数（1 起始 + 数据 + 校验 + 停止）
// [OUT  ] rCharMs    : REAL ｜ 单字符时间 ms
// [OUT  ] rGap35Ms   : REAL ｜ t3.5 门限 ms
// [OUT  ] rGap15Ms   : REAL ｜ t1.5 门限 ms
// [OUT  ] bFrameEnd  : BOOL ｜ 静默已达 t3.5（可判帧结束）
// [OUT  ] bWarnTight : BOOL ｜ t3.5 短于 1 ms（须用固定 1.75 ms 规则）
// [OUT  ] bBad       : BOOL ｜ 入参非法
// 计算口径 / formula:
//   每字符位数 = 1 + 数据位 + 校验位 + 停止位（无校验时亦占 1 位空闲，按规范计 11 位）
//   字符时间 = 位数 × 1000 / 波特率  [ms]
//   t3.5 = 3.5 × 字符时间；t1.5 = 1.5 × 字符时间
//   波特率 > 19200 时规范要求 t3.5 固定取 1.75 ms（本件以 bWarnTight 提示，门限仍按实测值给）
// 调用示例 / usage:
//   bEnd := FC_DL_ModbusRtuSilenceGapCheck(nBaud := 9600, nDataBits := 8, nParityBit := 1,
//           nStopBits := 1, rIdleGapMs := 5.2, nBitsPerChr => nB, rCharMs => rCm,
//           rGap35Ms => rG35, rGap15Ms => rG15, bFrameEnd => bFe,
//           bWarnTight => bTw, bBad => bB);
// 扫描周期 / 周期扫描（建议 1 ms 级任务，与串口接收中断计数配合）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 字节一律按 0~255 的 INT/DINT 传递，不引入 STRING，避免编码差异
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusRtuSilenceGapCheck : BOOL
VAR_INPUT
    nBaud      : INT;    // 波特率 [bps] / Baud rate
    nDataBits  : INT;    // 数据位 [-] / Data bits
    nParityBit : INT;    // 校验位个数 [-] / Parity bits
    nStopBits  : INT;    // 停止位 [-] / Stop bits
    rIdleGapMs : REAL;   // 实测静默 [ms] / Measured idle gap
END_VAR
VAR_OUTPUT
    nBitsPerChr : INT;   // 每字符位数 [-] / Bits per character
    rCharMs     : REAL;  // 字符时间 [ms] / Character time
    rGap35Ms    : REAL;  // t3.5 [ms] / t3.5 threshold
    rGap15Ms    : REAL;  // t1.5 [ms] / t1.5 threshold
    bFrameEnd   : BOOL;  // 帧结束 [-] / Frame end
    bWarnTight  : BOOL;  // 门限过短 [-] / Tight threshold
    bBad        : BOOL;  // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_1000  : REAL := 1000.0;   // ms 换算 [-] / per second
    DL_T35   : REAL := 3.5;      // 3.5 字符 [-] / 3.5 char times
    DL_T15   : REAL := 1.5;      // 1.5 字符 [-] / 1.5 char times
    DL_FAST  : REAL := 1.0;      // 过短门限 [ms] / tight threshold
END_VAR

// 段 1｜预置
FC_DL_ModbusRtuSilenceGapCheck := FALSE;
nBitsPerChr := 0;
rCharMs := 0.0;
rGap35Ms := 0.0;
rGap15Ms := 0.0;
bFrameEnd := FALSE;
bWarnTight := FALSE;
bBad := FALSE;

// 段 2｜非有限拦截
IF NOT (rIdleGapMs > -DL_BIG AND rIdleGapMs < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：波特率与位构成必须合法（8N1 也按 11 位计）
IF (nBaud <= 0) OR (nDataBits < 7) OR (nDataBits > 8) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nParityBit < 0) OR (nParityBit > 1) OR (nStopBits < 1) OR (nStopBits > 2) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rIdleGapMs < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜字符位与时间
nBitsPerChr := 1 + nDataBits + nParityBit + nStopBits;
rCharMs := INT_TO_REAL(nBitsPerChr) * DL_1000 / INT_TO_REAL(nBaud);
rGap35Ms := DL_T35 * rCharMs;
rGap15Ms := DL_T15 * rCharMs;

// 段 5｜帧结束判定（静默达到 t3.5 即可认为本帧完整）
IF rIdleGapMs >= rGap35Ms THEN
    bFrameEnd := TRUE;
END_IF;

// 段 6｜提示：高于 19200 时 t3.5 已短于收发器抖动，规范要求改固定 1.75 ms
IF rGap35Ms < DL_FAST THEN
    bWarnTight := TRUE;
END_IF;

FC_DL_ModbusRtuSilenceGapCheck := bFrameEnd;
END_FUNCTION
