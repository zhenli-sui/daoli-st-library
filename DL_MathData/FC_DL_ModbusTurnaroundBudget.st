(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTurnaroundBudget
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·Modbus 报文层
 * 功能 (Function)       :
 *                         从站应答时间与主站超时预算。主站超时设得太短，正常应答也被判丢（表现为「偶发无应答」）；
 *                         设得太长，一次掉站要等好几秒，整条轮询周期被拖垮。正确的超时 = 请求传输时间 + 从站
 *                         处理时间 + 应答传输时间 + 两次帧间隔，再乘安全系数。其中传输时间按「字符位 ÷ 波特率 ×
 *                         字节数」，而处理时间必须按最慢的那条功能码取（读写文件记录、诊断类明显慢于读寄存器）。
 *                         本件把这段预算算成一个数，并给出「是否已超过轮询周期一半」的告警——超了就说明这套配置
 *                         根本来不及轮完。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         Modbus over Serial Line V1.02 关于主站响应超时的建议（RTU 常取 1000 ms 量级）、
 *                         Modbus Application Protocol 对长任务（文件记录、诊断）的处理时间说明；预算分项与
 *                         「轮询周期一半」告警为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与四则运算，
 *                         零厂商私有库；不做物理层收发，只做报文语义与长度/时序计算
 * 接口约定 (Contract)   : 波特率 bps，字节数 0~255，时间 ms。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nBaud      : INT  ｜ 波特率 bps
// [IN   ] nDataBits  : INT  ｜ 数据位（8）
// [IN   ] nParityBit : INT  ｜ 校验位个数（0/1）
// [IN   ] nStopBits  : INT  ｜ 停止位（1/2）
// [IN   ] nReqBytes  : INT  ｜ 请求帧字节数（含地址与 CRC）
// [IN   ] nRespBytes : INT  ｜ 应答帧字节数（含地址与 CRC）
// [IN   ] rProcMs    : REAL ｜ 从站最慢处理时间 ms
// [IN   ] rCycleMs   : REAL ｜ 轮询周期 ms（用于占比告警）
// [OUT  ] rReqMs     : REAL ｜ 请求传输 ms
// [OUT  ] rRespMs    : REAL ｜ 应答传输 ms
// [OUT  ] rTimeoutMs : REAL ｜ 建议超时 ms（含 3 次帧间隔与 1.3 安全系数）
// [OUT  ] rSharePct  : REAL ｜ 超时占轮询周期 %
// [OUT  ] nLevel     : INT  ｜ 0 合理 1 占比 >50% 2 入参非法
// [OUT  ] bBad       : BOOL ｜ 入参非法
// 计算口径 / formula:
//   字符时间 = (1 + 数据位 + 校验位 + 停止位) × 1000 / 波特率  [ms]
//   请求传输 = 字符时间 × 请求字节数；应答传输 = 字符时间 × 应答字节数
//   建议超时 = (请求传输 + 处理 + 应答传输 + 3 × 字符时间) × 1.3
//   占比 = 超时 / 轮询周期 × 100
// 调用示例 / usage:
//   rT := FC_DL_ModbusTurnaroundBudget(nBaud := 9600, nDataBits := 8, nParityBit := 1,
//           nStopBits := 1, nReqBytes := 8, nRespBytes := 25, rProcMs := 30.0,
//           rCycleMs := 200.0, rReqMs => rRq, rRespMs => rRs, rTimeoutMs => rTo,
//           rSharePct => rSh, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（配置变更或轮询性能诊断时）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 字节一律按 0~255 的 INT/DINT 传递，不引入 STRING，避免编码差异
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusTurnaroundBudget : REAL
VAR_INPUT
    nBaud      : INT;    // 波特率 [bps] / Baud rate
    nDataBits  : INT;    // 数据位 [-] / Data bits
    nParityBit : INT;    // 校验位 [-] / Parity bits
    nStopBits  : INT;    // 停止位 [-] / Stop bits
    nReqBytes  : INT;    // 请求字节 [-] / Request bytes
    nRespBytes : INT;    // 应答字节 [-] / Response bytes
    rProcMs    : REAL;   // 从站处理 [ms] / Slave processing
    rCycleMs   : REAL;   // 轮询周期 [ms] / Poll cycle
END_VAR
VAR_OUTPUT
    rReqMs     : REAL;   // 请求传输 [ms] / Request transmission
    rRespMs    : REAL;   // 应答传输 [ms] / Response transmission
    rTimeoutMs : REAL;   // 建议超时 [ms] / Recommended timeout
    rSharePct  : REAL;   // 占周期 [%] / Share of cycle
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限闸 [-] / Finiteness gate
    DL_1000  : REAL := 1000.0;   // ms 换算 [-] / per second
    DL_GAPS  : REAL := 3.0;      // 预留帧间隔个数 [-] / gaps reserved
    DL_SAFE  : REAL := 1.3;      // 安全系数 [-] / safety factor
    DL_HUND  : REAL := 100.0;    // 百分制 [-] / percent
    DL_HALF  : REAL := 50.0;     // 占比告警 [%] / share warning
END_VAR
VAR
    rCharMs : REAL;   // 字符时间 [ms] / character time
    rCore   : REAL;   // 未放大前总量 [ms] / core total
END_VAR

// 段 1｜预置
FC_DL_ModbusTurnaroundBudget := 0.0;
rReqMs := 0.0;
rRespMs := 0.0;
rTimeoutMs := 0.0;
rSharePct := 0.0;
nLevel := 0;
bBad := FALSE;
rCharMs := 0.0;
rCore := 0.0;

// 段 2｜非有限拦截
IF NOT (rProcMs > -DL_BIG AND rProcMs < DL_BIG)
   OR NOT (rCycleMs > -DL_BIG AND rCycleMs < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (nBaud <= 0) OR (nDataBits < 7) OR (nDataBits > 8) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (nParityBit < 0) OR (nParityBit > 1) OR (nStopBits < 1) OR (nStopBits > 2) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (nReqBytes <= 0) OR (nRespBytes <= 0) OR (rProcMs < 0.0) OR (rCycleMs <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜字符时间与两段传输
rCharMs := INT_TO_REAL(1 + nDataBits + nParityBit + nStopBits) * DL_1000 / INT_TO_REAL(nBaud);
rReqMs := rCharMs * INT_TO_REAL(nReqBytes);
rRespMs := rCharMs * INT_TO_REAL(nRespBytes);

// 段 5｜超时预算（含三次帧间隔与安全系数）
rCore := rReqMs + rProcMs + rRespMs + DL_GAPS * rCharMs;
rTimeoutMs := rCore * DL_SAFE;

// 段 6｜占周期比例与告警
rSharePct := rTimeoutMs / rCycleMs * DL_HUND;
IF rSharePct > DL_HALF THEN
    nLevel := 1;    // 单站超时已吃掉半个轮询周期：须拆链路或降站数
END_IF;

FC_DL_ModbusTurnaroundBudget := rTimeoutMs;
END_FUNCTION
