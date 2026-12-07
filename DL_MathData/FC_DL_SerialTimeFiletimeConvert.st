(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialTimeFiletimeConvert
 * 类型 (Type)           : FC（通信：FILETIME/Unix 时间戳互转 + 日历分解）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 上位机/网关传来的时间戳有两种常见基准：Windows FILETIME
 *                         （自 1601-01-01 起的 100ns 计数，64 位）与 Unix 秒
 *                         （自 1970-01-01 起）。差值固定为 11,644,473,600 秒。
 *                         现场直接拿低 32 位当秒用，会得到 1970 年附近的乱日期
 *                         （因为低位只是 2^32 分之一段），而"时间错乱"的事件记录
 *                         在追溯时等于作废。本件用 64 位整数精确折算，再按公历
 *                         规则分解年月日时分秒（含闰年与月长），并给出星期与年内
 *                         天数，时区偏移由入参给（PLC 侧统一存 UTC 更稳）。
 *                         现场价值：跨系统事件时间可对齐，追溯不再错日。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据微软 FILETIME 定义
 *                         （100ns 自 1601-01-01 UTC）与 ISO 8601 日历表示
 *                         （闰年规则：4 年一闰、百年不闰、四百年再闰）独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         需平台支持 LWORD 64 位整数除法（IEC 61131-3 第 3 版）。
 * 接口约定 (Contract)   : nDir=0：读 udiHigh/udiLow（FILETIME）→ 输出 Unix 秒与
 *                         日历；nDir=1：读 udiLow 作为 Unix 秒 → 输出 FILETIME
 *                         高低位。nTzOffsetMin 为本地时区相对 UTC 的分钟数
 *                         （东八区 +480），仅影响日历输出，不影响 Unix 秒。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nDir          : INT   ｜ 0 FILETIME→Unix/日历，1 Unix→FILETIME
// [IN   ] udiHigh       : UDINT ｜ FILETIME 高 32 位
// [IN   ] udiLow        : UDINT ｜ FILETIME 低 32 位（nDir=1 时为 Unix 秒）
// [IN   ] nTzOffsetMin  : INT   ｜ 时区偏移（分钟），东八区 +480
// [OUT  ] diUnixSec     : DINT  ｜ Unix 秒（UTC）
// [OUT  ] udiFtHigh     : UDINT ｜ 反向转换的 FILETIME 高位
// [OUT  ] udiFtLow      : UDINT ｜ 反向转换的 FILETIME 低位
// [OUT  ] nYear         : INT   ｜ 年
// [OUT  ] nMonth        : INT   ｜ 月 1~12
// [OUT  ] nDay          : INT   ｜ 日 1~31
// [OUT  ] nHour         : INT   ｜ 时 0~23
// [OUT  ] nMinute       : INT   ｜ 分 0~59
// [OUT  ] nSecond       : INT   ｜ 秒 0~59
// [OUT  ] nWeekday      : INT   ｜ 星期 0=周日
// [OUT  ] nDayOfYear    : INT   ｜ 年内第几天 1~366
// [OUT  ] bPre1970      : BOOL  ｜ FILETIME 早于 1970（Unix 秒被钳为 0）
// [OUT  ] bValid        : BOOL  ｜ 转换有效
// 调用示例 / usage: nRc := FC_DL_SerialTimeFiletimeConvert(nDir := 0,
//     udiHigh := udiFtHi, udiLow := udiFtLo, nTzOffsetMin := 480,
//     diUnixSec => diSec, udiFtHigh => udiHi, udiFtLow => udiLo,
//     nYear => nY, nMonth => nM, nDay => nD, nHour => nH, nMinute => nMi,
//     nSecond => nS, nWeekday => nW, nDayOfYear => nDoy, bPre1970 => bPre,
//     bValid => bOk);
//   IF bOk THEN 事件记录写 nY/nM/nD nH:nMi:nS END_IF
// 扫描周期 / scan:   纯函数；仅事件落库或诊断时调用，含 ≤140 次年循环，
//                    不建议放在 1ms 级周期内
// 运行环境 / env:   IEC 61131-3 标准 ST（需 LWORD 除法）；CODESYS 3.5 /
//                    TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_SerialTimeFiletimeConvert : INT
VAR_INPUT
    nDir         : INT;
    udiHigh      : UDINT;
    udiLow       : UDINT;
    nTzOffsetMin : INT;
END_VAR
VAR_OUTPUT
    diUnixSec : DINT;
    udiFtHigh : UDINT;
    udiFtLow  : UDINT;
    nYear     : INT;
    nMonth    : INT;
    nDay      : INT;
    nHour     : INT;
    nMinute   : INT;
    nSecond   : INT;
    nWeekday  : INT;
    nDayOfYear: INT;
    bPre1970  : BOOL;
    bValid    : BOOL;
END_VAR
VAR
    lw      : LWORD;
    lwSec   : LWORD;
    diLocal : DINT;
    nDays   : DINT;
    nRem    : DINT;
    aMon    : ARRAY[1..12] OF INT;
    nY      : INT;
    nM      : INT;
    nD      : INT;
    nDim    : INT;
    bLeap   : BOOL;
    bLoop   : BOOL;
    i       : INT;
END_VAR

FC_DL_SerialTimeFiletimeConvert := 0;
diUnixSec := 0;
udiFtHigh := 0;
udiFtLow := 0;
nYear := 0;
nMonth := 0;
nDay := 0;
nHour := 0;
nMinute := 0;
nSecond := 0;
nWeekday := 0;
nDayOfYear := 0;
bPre1970 := FALSE;
bValid := FALSE;

IF nDir = 1 THEN
    (* 1a) Unix 秒（装在 udiLow）→ FILETIME：加基准差再乘 1e7 *)
    lw := UDINT_TO_LWORD(udiLow) + 11644473600;
    lw := lw * 10000000;
    udiFtHigh := LWORD_TO_UDINT(SHR(lw, 32));
    udiFtLow := LWORD_TO_UDINT(lw AND 16#00000000FFFFFFFF);
    diUnixSec := LWORD_TO_DINT(UDINT_TO_LWORD(udiLow));
ELSE
    (* 1b) FILETIME（高低位）→ 100ns 总计数 → 秒 *)
    lw := SHL(UDINT_TO_LWORD(udiHigh), 32) OR UDINT_TO_LWORD(udiLow);
    lwSec := lw / 10000000;
    IF lwSec >= 11644473600 THEN
        diUnixSec := LWORD_TO_DINT(lwSec - 11644473600);
    ELSE
        diUnixSec := 0;
        bPre1970 := TRUE;
    END_IF
END_IF

(* 2) 时区偏移 → 本地秒；负余数先补一天，避免日期整体偏移 *)
diLocal := diUnixSec + INT_TO_DINT(nTzOffsetMin) * 60;
nDays := diLocal / 86400;
nRem := diLocal MOD 86400;
IF nRem < 0 THEN
    nRem := nRem + 86400;
    nDays := nDays - 1;
END_IF

nHour := DINT_TO_INT(nRem / 3600);
nMinute := DINT_TO_INT((nRem MOD 3600) / 60);
nSecond := DINT_TO_INT(nRem MOD 60);

(* 3) 日计数（1970-01-01 起）→ 公历年月日 *)
IF nDays < 0 THEN
    (* 1970 以前不支持按日历展开，保留 Unix 秒输出并标无效 *)
    nYear := 1970;
    nMonth := 1;
    nDay := 1;
    bValid := FALSE;
    FC_DL_SerialTimeFiletimeConvert := 2;
    RETURN;
END_IF

nY := 1970;
bLoop := TRUE;
WHILE bLoop DO
    bLeap := ((nY MOD 4) = 0) AND (((nY MOD 100) <> 0) OR ((nY MOD 400) = 0));
    IF bLeap THEN
        nDim := 366;
    ELSE
        nDim := 365;
    END_IF
    IF nDays >= INT_TO_DINT(nDim) THEN
        nDays := nDays - INT_TO_DINT(nDim);
        nY := nY + 1;
    ELSE
        bLoop := FALSE;
    END_IF
END_WHILE

nYear := nY;
bLeap := ((nY MOD 4) = 0) AND (((nY MOD 100) <> 0) OR ((nY MOD 400) = 0));

aMon[1] := 31; aMon[2] := 28; aMon[3] := 31; aMon[4] := 30;
aMon[5] := 31; aMon[6] := 30; aMon[7] := 31; aMon[8] := 31;
aMon[9] := 30; aMon[10] := 31; aMon[11] := 30; aMon[12] := 31;
IF bLeap THEN
    aMon[2] := 29;
END_IF

nM := 1;
WHILE (nM < 12) AND (nDays >= INT_TO_DINT(aMon[nM])) DO
    nDays := nDays - INT_TO_DINT(aMon[nM]);
    nM := nM + 1;
END_WHILE

nMonth := nM;
nDay := DINT_TO_INT(nDays) + 1;

(* 4) 年内天数与星期（1970-01-01 为周四，周日记 0） *)
nDayOfYear := DINT_TO_INT(nDays) + 1;
i := 1;
WHILE i < nM DO
    nDayOfYear := nDayOfYear + aMon[i];
    i := i + 1;
END_WHILE

nWeekday := DINT_TO_INT((diLocal / 86400 + 4) MOD 7);
IF nWeekday < 0 THEN
    nWeekday := nWeekday + 7;
END_IF

bValid := TRUE;

END_FUNCTION
