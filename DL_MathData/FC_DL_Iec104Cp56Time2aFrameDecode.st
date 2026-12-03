(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104Cp56Time2aFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 60870-5-104
 * 功能 (Function)       : CP56Time2a 七字节时标解码与合理性校验。解码必须屏蔽各字节的保留位
 *                         （分 bit6、时 bit6、日 bit5~7、月 bit4~7、年 bit7），否则保留位
 *                         一旦被对方置位，解码出的时间会整体跳变；同时 IV 位为 1 表示
 *                         时标无效，此时应使用接收时刻而不是报文时标。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-4 第 6.8 节
 *                         CP56Time2a 位域定义；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；BYTE 掩码与移位。
 * 接口约定 (Contract)   : 输出分内毫秒与年月日时分；域越界置 bBad 并给出 0 值。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] b0..b6   : BYTE ｜ 七字节线序
// [OUT  ] nMilli   : INT  ｜ 分内毫秒 0~59999
// [OUT  ] nMinute  : INT  ｜ 分 0~59
// [OUT  ] nHour    : INT  ｜ 时 0~23
// [OUT  ] nDay     : INT  ｜ 日 1~31
// [OUT  ] nMonth   : INT  ｜ 月 1~12
// [OUT  ] nYear    : INT  ｜ 年（2000 偏移）
// [OUT  ] bInvalid : BOOL ｜ IV 位
// [OUT  ] bSummer  : BOOL ｜ SU 位
// [OUT  ] bBad     : BOOL ｜ 域越界
// [RET  ] 解码有效 : BOOL
// 计算口径 / formula: ms = b0 + b1*256；min = b2 AND 16#3F；hour = b3 AND 16#1F；day = b4 AND 16#1F；month = b5 AND 16#0F；year = b6 AND 16#7F
// 调用示例 / usage:
//   bOk := FC_DL_Iec104Cp56Time2aFrameDecode(b0 := 16#D0, b1 := 16#30, b2 := 16#22,
//   b3 := 16#0C, b4 := 16#04, b5 := 16#0C, b6 := 16#1A, nMilli => nM, nMinute => nMi,
//   nHour => nH, nDay => nD, nMonth => nMo, nYear => nY, bInvalid => bI,
//   bSummer => bS, bBad => bB);
// 扫描周期 / scan:  事件触发（每帧解析时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；月/日不做日历合法性（2 月 30 日）深检，交上层
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec104Cp56Time2aFrameDecode : BOOL
VAR_INPUT
    b0 : BYTE;   // 毫秒低 / ms low
    b1 : BYTE;   // 毫秒高 / ms high
    b2 : BYTE;   // 分 / Minute
    b3 : BYTE;   // 时 / Hour
    b4 : BYTE;   // 日 / Day
    b5 : BYTE;   // 月 / Month
    b6 : BYTE;   // 年 / Year
END_VAR
VAR_OUTPUT
    nMilli   : INT;    // 分内毫秒 [ms] / Milliseconds [ms]
    nMinute  : INT;    // 分 / Minute
    nHour    : INT;    // 时 / Hour
    nDay     : INT;    // 日 / Day
    nMonth   : INT;    // 月 / Month
    nYear    : INT;    // 年 / Year
    bInvalid : BOOL;   // 无效标志 / Invalid
    bSummer  : BOOL;   // 夏令时 / Summer time
    bBad     : BOOL;   // 域越界 / Out of range
END_VAR
VAR CONSTANT
    DL_MS_MAX : INT := 59999;   // 毫秒上限 / Millisecond ceiling
END_VAR

FC_DL_Iec104Cp56Time2aFrameDecode := FALSE;
nMilli := 0;
nMinute := 0;
nHour := 0;
nDay := 0;
nMonth := 0;
nYear := 0;
bInvalid := FALSE;
bSummer := FALSE;
bBad := FALSE;

nMilli := BYTE_TO_INT(b0) + BYTE_TO_INT(b1) * 256;

nMinute := BYTE_TO_INT(b2 AND 16#3F);
IF (b2 AND 16#80) <> 0 THEN
    bInvalid := TRUE;
END_IF;

nHour := BYTE_TO_INT(b3 AND 16#1F);
IF (b3 AND 16#80) <> 0 THEN
    bSummer := TRUE;
END_IF;

nDay := BYTE_TO_INT(b4 AND 16#1F);
nMonth := BYTE_TO_INT(b5 AND 16#0F);
nYear := BYTE_TO_INT(b6 AND 16#7F);

// 域校验：越界说明位域解读与对端不一致，必须报错而不是给个"差不多"的时间
IF (nMilli < 0) OR (nMilli > DL_MS_MAX) THEN
    bBad := TRUE;
END_IF;
IF (nMinute < 0) OR (nMinute > 59) THEN
    bBad := TRUE;
END_IF;
IF (nHour < 0) OR (nHour > 23) THEN
    bBad := TRUE;
END_IF;
IF (nDay < 1) OR (nDay > 31) THEN
    bBad := TRUE;
END_IF;
IF (nMonth < 1) OR (nMonth > 12) THEN
    bBad := TRUE;
END_IF;

IF bBad THEN
    nMilli := 0;
    nMinute := 0;
    nHour := 0;
    nDay := 0;
    nMonth := 0;
    nYear := 0;
    RETURN;
END_IF;

FC_DL_Iec104Cp56Time2aFrameDecode := TRUE;
END_FUNCTION
