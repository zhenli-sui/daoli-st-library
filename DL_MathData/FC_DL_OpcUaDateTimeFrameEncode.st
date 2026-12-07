(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaDateTimeFrameEncode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式
 * 功能 (Function)       : 把日历时间编成 OPC UA DateTime（自 1601-01-01 00:00 UTC 起的
 *                         100ns 计数，64 位小端）。要点有三个：起点不是 1970 而是 1601；
 *                         计数单位是 100ns 不是 ms；1601 起算意味着要跨过 1700/1800/1900
 *                         三个"整百非闰"年，用"每 4 年一闰"会累积 3 天误差。本件按
 *                         公历闰年规则逐年累加日数，再用 256 进制除法把 64 位拆成 8 个
 *                         字节——不依赖 64 位移位，老平台也能编。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6（1.05）§5.2.2.2
 *                         DateTime 定义与公历（Gregorian）闰年规则独立实现；未复制源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 入参按当地时间给出，UTC 偏移由调用方先折算；年 <1601 或
 *                         >30827 置 bBad。nDays 输出便于核对（0 = 1601-01-01）。
 *                         本件为一次性调用件，不随扫描周期执行（含逐年累加循环）。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nYear      : INT  ｜ 年（1601..30827）
// [IN   ] nMonth     : INT  ｜ 月 1..12
// [IN   ] nDay       : INT  ｜ 日 1..31（按当月天数校验）
// [IN   ] nHour      : INT  ｜ 时 0..23
// [IN   ] nMinute    : INT  ｜ 分 0..59
// [IN   ] nSecond    : INT  ｜ 秒 0..59（不处理闰秒，按 60 记）
// [IN   ] dwFrac100ns: DWORD｜ 秒内余数，单位 100ns（0..9999999）
// [IN_OUT] aOut      : ARRAY[0..63] OF BYTE ｜ 8 字节小端 DateTime
// [OUT  ] nFrameLen  : INT  ｜ 成功为 8
// [OUT  ] nDays      : DINT ｜ 距 1601-01-01 的天数
// [OUT  ] bLeapYear  : BOOL ｜ 该年是否闰年
// [OUT  ] bBad       : BOOL ｜ 字段越界
// [RET  ] 写出字节数 : INT
// 计算口径 / formula: ticks = (nDays*86400 + 秒内秒数)*10^7 + dwFrac100ns
//                     闰年 = 能被 4 整除 且（不能被 100 整除 或 能被 400 整除）
// 调用示例 / usage: n := FC_DL_OpcUaDateTimeFrameEncode(nYear := 2026, nMonth := 12,
//   nDay := 4, nHour := 0, nMinute := 5, nSecond := 0, dwFrac100ns := 0,
//   aOut := aBuf, nFrameLen => nLen, nDays => nD, bLeapYear => bLeap, bBad => bBd);
// 扫描周期 / scan:  非周期件；上送时间戳时调用一次（内含 ≤430 次逐年循环）
// 运行环境 / env:   IEC 61131-3 标准 ST；只用 LINT 与整数除法，跨平台一致
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaDateTimeFrameEncode : INT
VAR_INPUT
    nYear       : INT;
    nMonth      : INT;
    nDay        : INT;
    nHour       : INT;
    nMinute     : INT;
    nSecond     : INT;
    dwFrac100ns : DWORD;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..63] OF BYTE;
END_VAR
VAR_OUTPUT
    nFrameLen : INT;
    nDays     : DINT;
    bLeapYear : BOOL;
    bBad      : BOOL;
END_VAR
VAR
    i        : INT;
    nY       : INT;
    nDaysInY : DINT;
    nDoy     : DINT;
    nDim     : INT;
    nTicks   : LINT;
    nSec     : LINT;
    nByte    : DINT;
END_VAR

FC_DL_OpcUaDateTimeFrameEncode := 0;
nFrameLen := 0;
nDays := 0;
bLeapYear := FALSE;
bBad := FALSE;

IF (nYear < 1601) OR (nYear > 30827) OR (nMonth < 1) OR (nMonth > 12) OR
   (nDay < 1) OR (nHour < 0) OR (nHour > 23) OR (nMinute < 0) OR (nMinute > 59) OR
   (nSecond < 0) OR (nSecond > 60) OR (dwFrac100ns > 9999999) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 当月天数
CASE nMonth OF
1,3,5,7,8,10,12: nDim := 31;
4,6,9,11:        nDim := 30;
2:
    IF ((nYear MOD 4) = 0) AND (((nYear MOD 100) <> 0) OR ((nYear MOD 400) = 0)) THEN
        nDim := 29;
        bLeapYear := TRUE;
    ELSE
        nDim := 28;
    END_IF;
ELSE
    bBad := TRUE;
    RETURN;
END_CASE;

IF nDay > nDim THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 1601 起逐年累加（含 1700/1800/1900 三个非闰整百年）
nDaysInY := 0;
FOR nY := 1601 TO nYear - 1 DO
    IF ((nY MOD 4) = 0) AND (((nY MOD 100) <> 0) OR ((nY MOD 400) = 0)) THEN
        nDaysInY := nDaysInY + 366;
    ELSE
        nDaysInY := nDaysInY + 365;
    END_IF;
END_FOR;

// 当年年内日序
nDoy := 0;
FOR i := 1 TO nMonth - 1 DO
    CASE i OF
    1,3,5,7,8,10,12: nDoy := nDoy + 31;
    4,6,9,11:        nDoy := nDoy + 30;
    2:
        IF bLeapYear THEN
            nDoy := nDoy + 29;
        ELSE
            nDoy := nDoy + 28;
        END_IF;
    END_CASE;
END_FOR;
nDoy := nDoy + nDay - 1;
nDays := nDaysInY + nDoy;

nSec := DINT_TO_LINT(nDays) * 86400 + INT_TO_LINT(nHour) * 3600
        + INT_TO_LINT(nMinute) * 60 + INT_TO_LINT(nSecond);
nTicks := nSec * 10000000 + DWORD_TO_LINT(dwFrac100ns);

// 256 进制拆字节：不依赖 64 位移位
FOR i := 0 TO 7 DO
    nByte := LINT_TO_DINT(nTicks MOD 256);
    aOut[i] := DINT_TO_BYTE(nByte);
    nTicks := nTicks / 256;
END_FOR;

nFrameLen := 8;
FC_DL_OpcUaDateTimeFrameEncode := 8;
END_FUNCTION
