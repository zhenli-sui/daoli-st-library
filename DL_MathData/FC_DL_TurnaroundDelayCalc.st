(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TurnaroundDelayCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 半双工 RS-485 的收→发转向延时预算。收完最后一帧到拉高 DE 之间
 *                         若不给足时间，末字节的停止位会被驱动器吃掉（从站报 CRC 错、
 *                         主站报超时）；给太长又压低轮询吞吐。本件把三项可算的量加起来：
 *                         末字符传输时间 + 收发器使能时间 + 电缆传播时间。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TIA/EIA-485-A 驱动器使能/禁用时间
 *                         定义、双绞线信号传播速度约 5 ns/m 的工程取值，以及异步字符
 *                         位结构；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；整数运算。
 * 接口约定 (Contract)   : nBaud ≤0、nCharBits 不在 8..12、nDriverUs <0、nCableM <0 → bErr；
 *                         输出 nDelayUs 为建议延时（µs），nDelayMs 为其向上取整（≥1），
 *                         并额外输出 20% 余量后的保守值 nSafeUs 供现场整定。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nBaud     : DINT ｜ 波特率
// [IN   ] nCharBits : INT ｜ 单字符总位数（含起始/校验/停止，可由 FrameGapTimerCalc 得到）
// [IN   ] nDriverUs : DINT ｜ 收发器使能时间（典型 100~500 µs，查器件手册）
// [IN   ] nCableM   : DINT ｜ 电缆长度（m），用于传播延时
// [OUT  ] nDelayUs  : DINT ｜ 理论最小延时
// [OUT  ] nSafeUs   : DINT ｜ 加 20% 余量的建议值
// [OUT  ] nDelayMs  : INT ｜ 向上取整的毫秒值（供 TON 用）
// [OUT  ] bErr      : BOOL ｜ 参数非法
// [RET  ] 传播延时 µs : DINT
// 计算口径 / formula: charUs = ceil(charBits*1e6/baud)；propUs = ceil(cableM*5/1000)；
//   delayUs = charUs + driverUs + propUs；safeUs = ceil(delayUs*1.2)
// 调用示例 / usage: nP := FC_DL_TurnaroundDelayCalc(nBaud := 9600, nCharBits := 11,
//   nDriverUs := 250, nCableM := 300, nDelayUs => nDU, nSafeUs => nSU, nDelayMs => nDM, bErr => bE);
// 扫描周期 / scan:  FUNCTION 无状态；链路参数固定后算一次，写入通信状态机的转向定时器
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TurnaroundDelayCalc : DINT
VAR_INPUT
    nBaud     : DINT;
    nCharBits : INT;
    nDriverUs : DINT;
    nCableM   : DINT;
END_VAR
VAR_OUTPUT
    nDelayUs  : DINT;
    nSafeUs   : DINT;
    nDelayMs  : INT;
    bErr      : BOOL;
END_VAR
VAR
    nCharUs : DINT;
    nPropUs : DINT;
END_VAR

nDelayUs := 0;
nSafeUs := 0;
nDelayMs := 0;
bErr := FALSE;
FC_DL_TurnaroundDelayCalc := 0;

IF (nBaud <= 0) OR (nCharBits < 8) OR (nCharBits > 12) OR
   (nDriverUs < 0) OR (nCableM < 0) THEN
    bErr := TRUE;
    RETURN;
END_IF;

nCharUs := (INT_TO_DINT(nCharBits) * 1000000 + nBaud - 1) / nBaud;
nPropUs := (nCableM * 5 + 999) / 1000;             (* 5 ns/m → µs，向上取整 *)

FC_DL_TurnaroundDelayCalc := nPropUs;
nDelayUs := nCharUs + nDriverUs + nPropUs;
nSafeUs := (nDelayUs * 12 + 9) / 10;               (* ×1.2 *)

nDelayMs := DINT_TO_INT((nSafeUs + 999) / 1000);
IF nDelayMs < 1 THEN
    nDelayMs := 1;
END_IF;

END_FUNCTION
