(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameGapTimerCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 按波特率与字符格式推算串行链路的「帧间静默」与「字符超时」两个
 *                         时间预算。Modbus RTU 规定 3.5 字符静默为帧界、1.5 字符为字符
 *                         超时，高波特率下还规定固定取 1750 µs。这些值算错，现场就是
 *                         「115200 下偶发把两帧当一帧收」——本件把口径固化成公式。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus over Serial Line V1.02
 *                         §2.5.1.1（RTU 帧定界 t3.5 / t1.5，>19200 bps 固定 1750 µs）
 *                         与异步字符位结构（起始位 + 数据位 + 校验位 + 停止位）定义；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；整数运算。
 * 接口约定 (Contract)   : nBaud ≤0 或 nDataBits 不在 5..8 或 nParity 不在 0..2 或
 *                         nStopBits 不在 1..2 → 置 bErr、全部输出 0；
 *                         输出以毫秒为单位的向上取整值，另附 µs 精确值供高精度定时器用。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nBaud     : DINT ｜ 波特率，如 9600 / 115200
// [IN   ] nDataBits : INT ｜ 数据位 5..8
// [IN   ] nParity   : INT ｜ 0 无 / 1 奇 / 2 偶（奇偶各占 1 位）
// [IN   ] nStopBits : INT ｜ 停止位 1..2
// [OUT  ] nCharUs   : DINT ｜ 单字符时长（µs，向上取整）
// [OUT  ] nGapMs    : INT ｜ 帧间静默 t3.5（ms，向上取整，最小 1）
// [OUT  ] nCharToMs : INT ｜ 字符超时 t1.5（ms，向上取整，最小 1）
// [OUT  ] bErr      : BOOL ｜ 参数非法
// [RET  ] 每字符位数 : INT ｜ 含起始位与停止位
// 计算口径 / formula: bits = 1 + dataBits + (parity>0 ? 1 : 0) + stopBits；
//   charUs = ceil(bits*1e6/baud)；gapUs = ceil(3.5*charUs)，baud>19200 时 gapUs=1750；
//   charToUs = ceil(1.5*charUs)
// 调用示例 / usage: nBits := FC_DL_FrameGapTimerCalc(nBaud := 115200, nDataBits := 8,
//   nParity := 2, nStopBits := 1, nCharUs => nCU, nGapMs => nGap, nCharToMs => nTO, bErr => bE);
// 扫描周期 / scan:  FUNCTION 无状态；链路参数变更（改波特率）后重算一次即可，不必每周期调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FrameGapTimerCalc : INT
VAR_INPUT
    nBaud     : DINT;
    nDataBits : INT;
    nParity   : INT;
    nStopBits : INT;
END_VAR
VAR_OUTPUT
    nCharUs   : DINT;
    nGapMs    : INT;
    nCharToMs : INT;
    bErr      : BOOL;
END_VAR
VAR
    nBits   : INT;
    nGapUs  : DINT;
    nToUs   : DINT;
END_VAR

nCharUs := 0;
nGapMs := 0;
nCharToMs := 0;
bErr := FALSE;
FC_DL_FrameGapTimerCalc := 0;

IF (nBaud <= 0) OR (nDataBits < 5) OR (nDataBits > 8) OR
   (nParity < 0) OR (nParity > 2) OR (nStopBits < 1) OR (nStopBits > 2) THEN
    bErr := TRUE;
    RETURN;
END_IF;

nBits := 1 + nDataBits + nStopBits;                (* 起始位 + 数据位 + 停止位 *)
IF nParity > 0 THEN
    nBits := nBits + 1;                            (* 奇/偶校验占 1 位 *)
END_IF;
FC_DL_FrameGapTimerCalc := nBits;

(* 字符时长（µs，向上取整）：bits*1000000/baud *)
nCharUs := (INT_TO_DINT(nBits) * 1000000 + nBaud - 1) / nBaud;

(* t3.5 帧间静默；>19200 bps 按标准固定 1750 µs *)
IF nBaud > 19200 THEN
    nGapUs := 1750;
ELSE
    nGapUs := (nCharUs * 7 + 1) / 2;               (* 3.5 字符 = 7/2 *)
END_IF;

(* t1.5 字符超时 *)
nToUs := (nCharUs * 3 + 1) / 2;

nGapMs := DINT_TO_INT((nGapUs + 999) / 1000);
IF nGapMs < 1 THEN
    nGapMs := 1;
END_IF;
nCharToMs := DINT_TO_INT((nToUs + 999) / 1000);
IF nCharToMs < 1 THEN
    nCharToMs := 1;
END_IF;

END_FUNCTION
