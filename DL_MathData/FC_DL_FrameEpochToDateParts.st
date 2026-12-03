(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameEpochToDateParts
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : Unix 纪元秒 → 年月日时分秒 + 星期。用于把网关/上位机下发的
 *                         时间戳还原成人能看的日历，供 HMI 与报警记录显示。不依赖
 *                         系统 RTC 与任何时间函数库，纯整数推算，故离线仿真与
 *                         跨平台移植结果一致。用 civil_from_days 算法（Howard Hinnant
 *                         的 days_from_civil 逆变换，公有领域算法思想）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 8601 纪元定义（1970-01-01T00:00:00Z）、
 *                         ISO 8601 星期编号（周一=1..周日=7）与以 400 年为一周期的
 *                         公历闰年规则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         仅 DINT 四则运算，无库依赖。
 * 接口约定 (Contract)   : 输入 DINT 有符号上限 → 支持 1970-01-01..2038-01-19（Y2K38）。
 *                         nTzOffsetSec 为本地时区偏移（东八区 = 28800），可为负。
 *                         输入越界置 bOutOfRange 并返回 FALSE，输出保持 0 不写垃圾。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nEpoch      : DINT ｜ 纪元秒（UTC）
// [IN   ] nTzOffsetSec: DINT ｜ 时区偏移秒，东八区 28800
// [OUT  ] nYear       : INT ｜ 1970..2038
// [OUT  ] nMon        : INT ｜ 1..12
// [OUT  ] nDay        : INT ｜ 1..31
// [OUT  ] nHour       : INT ｜ 0..23
// [OUT  ] nMin        : INT ｜ 0..59
// [OUT  ] nSec        : INT ｜ 0..59
// [OUT  ] nDow        : INT ｜ 星期 1=周一 .. 7=周日
// [OUT  ] bOutOfRange : BOOL ｜ 输入为负或超出 2038 上限
// [RET  ] 是否成功 : BOOL
// 计算口径 / formula: days = (nEpoch+nTz)/86400；era = z/146097，yoe 用 1460/36524/146096 修正
// 调用示例 / usage: bOk := FC_DL_FrameEpochToDateParts(nEpoch := nTs, nTzOffsetSec := 28800,
//   nYear => nY, nMon => nMo, nDay => nD, nHour => nH, nMin => nMi, nSec => nS, nDow => nW);
// 扫描周期 / scan:  FUNCTION 无状态；每次需要显示或落盘时调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FrameEpochToDateParts : BOOL
VAR_INPUT
    nEpoch       : DINT;
    nTzOffsetSec : DINT;
END_VAR
VAR_OUTPUT
    nYear       : INT;
    nMon        : INT;
    nDay        : INT;
    nHour       : INT;
    nMin        : INT;
    nSec        : INT;
    nDow        : INT;
    bOutOfRange : BOOL;
END_VAR
VAR
    nLoc  : DINT;
    nDays : DINT;
    nSod  : DINT;
    z     : DINT;
    era   : DINT;
    doe   : DINT;
    yoe   : DINT;
    doy   : DINT;
    mp    : DINT;
    y     : DINT;
    m     : DINT;
    d     : DINT;
END_VAR

FC_DL_FrameEpochToDateParts := FALSE;
bOutOfRange := FALSE;
nYear := 0;
nMon := 0;
nDay := 0;
nHour := 0;
nMin := 0;
nSec := 0;
nDow := 0;

(* 2038-01-19T03:14:07Z = 2147483647 *)
IF (nEpoch < 0) OR (nEpoch > 2147483647) THEN
    bOutOfRange := TRUE;
    RETURN;
END_IF;

IF (nTzOffsetSec < -50400) OR (nTzOffsetSec > 50400) THEN
    bOutOfRange := TRUE;                       (* 时区偏移超出 ±14h *)
    RETURN;
END_IF;

nLoc := nEpoch + nTzOffsetSec;
IF nLoc < 0 THEN
    bOutOfRange := TRUE;                       (* 1970 之前不属于本件口径 *)
    RETURN;
END_IF;

nDays := nLoc / 86400;
nSod := nLoc MOD 86400;

nHour := DINT_TO_INT(nSod / 3600);
nMin := DINT_TO_INT((nSod MOD 3600) / 60);
nSec := DINT_TO_INT(nSod MOD 60);

(* civil_from_days：以 0000-03-01 为纪元原点 *)
z := nDays + 719468;
era := z / 146097;
doe := z - era * 146097;
yoe := (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
y := yoe + era * 400;
doy := doe - (365 * yoe + yoe / 4 - yoe / 100);
mp := (5 * doy + 2) / 153;
d := doy - (153 * mp + 2) / 5 + 1;
IF mp < 10 THEN
    m := mp + 3;
ELSE
    m := mp - 9;
END_IF;
IF m <= 2 THEN
    y := y + 1;
END_IF;

nYear := DINT_TO_INT(y);
nMon := DINT_TO_INT(m);
nDay := DINT_TO_INT(d);

(* 星期：1970-01-01 为周四 = 4 *)
nDow := DINT_TO_INT(((nDays + 3) MOD 7) + 1);

IF (nYear < 1970) OR (nYear > 2038) OR (nMon < 1) OR (nMon > 12)
   OR (nDay < 1) OR (nDay > 31) THEN
    bOutOfRange := TRUE;
    RETURN;
END_IF;

FC_DL_FrameEpochToDateParts := TRUE;

END_FUNCTION
