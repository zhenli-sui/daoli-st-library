(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104Cp56Time2aFrameEncode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 60870-5-104
 * 功能 (Function)       : CP56Time2a 七字节时标编码。毫秒为 16 位小端（0~59999，即"分内毫秒"
 *                         而非整点毫秒）；分钟字节 bit7 为 IV（无效标志）、bit6 为保留；
 *                         小时字节 bit7 为 SU（夏令时）；日字节 bit5~7 保留；月字节 bit4~7
 *                         保留；年字节为 2000 偏移的两位年份。把毫秒写成整点毫秒是最常见
 *                         的错，会让对方时间跳变到错误的小时。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-4 第 6.8 节
 *                         CP56Time2a 定义与 IEC 60870-5-104 引用；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；BYTE 位运算。
 * 接口约定 (Contract)   : 毫秒为分内毫秒 0~59999；年份为 2000 偏移（26 表示 2026）。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nMilli   : INT  ｜ 分内毫秒 0~59999
// [IN   ] nMinute  : INT  ｜ 分 0~59
// [IN   ] nHour    : INT  ｜ 时 0~23
// [IN   ] nDay     : INT  ｜ 日 1~31
// [IN   ] nMonth   : INT  ｜ 月 1~12
// [IN   ] nYear    : INT  ｜ 年（2000 偏移）0~99
// [IN   ] bInvalid : BOOL ｜ IV 无效标志
// [IN   ] bSummer  : BOOL ｜ SU 夏令时标志
// [OUT  ] b0..b6   : BYTE ｜ 七字节线序
// [OUT  ] bBad     : BOOL ｜ 入参非法
// [RET  ] 编码成功 : BOOL
// 计算口径 / formula: b0/b1 = ms 小端；b2 = min|(IV?16#80)；b3 = hour|(SU?16#80)；b4=day；b5=month；b6=year
// 调用示例 / usage:
//   bOk := FC_DL_Iec104Cp56Time2aFrameEncode(nMilli := 12500, nMinute := 34,
//   nHour := 12, nDay := 4, nMonth := 12, nYear := 26, bInvalid := FALSE,
//   bSummer := FALSE, b0 => nB0, b1 => nB1, b2 => nB2, b3 => nB3, b4 => nB4,
//   b5 => nB5, b6 => nB6, bBad => bB);
// 扫描周期 / scan:  事件触发（每帧组包时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；毫秒超 59999 判非法，不静默取模
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec104Cp56Time2aFrameEncode : BOOL
VAR_INPUT
    nMilli   : INT;    // 分内毫秒 [ms] / Milliseconds within minute [ms]
    nMinute  : INT;    // 分 [min] / Minute [min]
    nHour    : INT;    // 时 [h] / Hour [h]
    nDay     : INT;    // 日 [d] / Day [d]
    nMonth   : INT;    // 月 [mon] / Month [mon]
    nYear    : INT;    // 年 [yy] / Year offset from 2000 [yy]
    bInvalid : BOOL;   // 无效标志 / Invalid flag
    bSummer  : BOOL;   // 夏令时 / Summer time
END_VAR
VAR_OUTPUT
    b0   : BYTE;       // 毫秒低 / ms low
    b1   : BYTE;       // 毫秒高 / ms high
    b2   : BYTE;       // 分 / Minute
    b3   : BYTE;       // 时 / Hour
    b4   : BYTE;       // 日 / Day
    b5   : BYTE;       // 月 / Month
    b6   : BYTE;       // 年 / Year
    bBad : BOOL;       // 入参非法 / Bad input
END_VAR
VAR
    dwMs : DWORD;      // 毫秒转无符号 / Milliseconds as unsigned
    nTmp : INT;        // 临时字节值 / Temporary byte value
END_VAR
VAR CONSTANT
    DL_MS_MAX : INT := 59999;   // 分内毫秒上限 / Millisecond ceiling
END_VAR

FC_DL_Iec104Cp56Time2aFrameEncode := FALSE;
b0 := 0;
b1 := 0;
b2 := 0;
b3 := 0;
b4 := 0;
b5 := 0;
b6 := 0;
bBad := FALSE;

IF (nMilli < 0) OR (nMilli > DL_MS_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nMinute < 0) OR (nMinute > 59) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nHour < 0) OR (nHour > 23) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nDay < 1) OR (nDay > 31) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nMonth < 1) OR (nMonth > 12) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nYear < 0) OR (nYear > 99) THEN
    bBad := TRUE;
    RETURN;
END_IF;

dwMs := INT_TO_DWORD(nMilli);
b0 := DWORD_TO_BYTE(dwMs);
b1 := DWORD_TO_BYTE(SHR(dwMs, 8));

nTmp := nMinute;
IF bInvalid THEN
    nTmp := nTmp + 128;      // bit7 = IV
END_IF;
b2 := DWORD_TO_BYTE(INT_TO_DWORD(nTmp));

nTmp := nHour;
IF bSummer THEN
    nTmp := nTmp + 128;      // bit7 = SU
END_IF;
b3 := DWORD_TO_BYTE(INT_TO_DWORD(nTmp));

b4 := DWORD_TO_BYTE(INT_TO_DWORD(nDay));      // bit5~7 保留为 0
b5 := DWORD_TO_BYTE(INT_TO_DWORD(nMonth));    // bit4~7 保留为 0
b6 := DWORD_TO_BYTE(INT_TO_DWORD(nYear));     // bit7 保留为 0

FC_DL_Iec104Cp56Time2aFrameEncode := TRUE;
END_FUNCTION
