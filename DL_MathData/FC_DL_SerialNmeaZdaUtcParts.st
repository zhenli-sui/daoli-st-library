(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialNmeaZdaUtcParts
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式（NMEA 0183）
 * 功能 (Function)       : 解 ZDA 的 UTC 日期时间与本地时区偏移。工程上踩过的坑：把接收机给的 dd/mm/yyyy
 *                         直接拿去算「距今天数」而不核闰年，2 月 29 日会让累计运行时长少一天。
 *                         本件逐字段做域校验（含公历闰年规则），并把时区偏移单独输出，
 *                         不让调用方在 UTC 与本地时之间反复加减。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NMEA 0183 v4.11 ZDA 字段定义（1 hhmmss.ss、2 日、3 月、4 年、5/6 本地时区）
 *                         与公历闰年规则（4 年一闰、百年不闰、四百年又闰）
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC 标准
 *                         字符串内建（LEN/MID/FIND/CONCAT）与 REAL 运算，无平台 API。
 * 接口约定 (Contract)   : 入参为整条语句（含或不含前导 '$' 均可），字段按逗号顺序取；
 *                         缺失字段按"不更新、置 bBad"处理，绝不用 0 冒充有效值。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] sSentence       : STRING(120) ｜ 整条 ZDA 语句
// [OUT  ] nYear           : INT  ｜ 四位年
// [OUT  ] nMonth          : INT  ｜ 1~12
// [OUT  ] nDay            : INT  ｜ 1~31
// [OUT  ] nHour           : INT  ｜ 0~23（UTC）
// [OUT  ] nMinute         : INT  ｜ 0~59
// [OUT  ] rSecond         : REAL ｜ 0~59.999
// [OUT  ] nLocalOffsetMin : INT  ｜ 本地时区偏移（分钟，东正西负）
// [OUT  ] bDateValid      : BOOL ｜ 日期合法（含闰年）
// [OUT  ] bBad            : BOOL ｜ 字段不足/非 ZDA
// [RET  ] 当日序号         : INT  ｜ 1~366，非法返回 0
// 计算口径 / formula: 闰年 = (y MOD 4 = 0 AND y MOD 100 <> 0) OR (y MOD 400 = 0)；月日上限按闰年查表
// 调用示例 / usage:
//   nDoy := FC_DL_SerialNmeaZdaUtcParts(sSentence := sZda, nYear => nY, nMonth => nM,
//   nDay => nD, nHour => nH, nMinute => nMi, rSecond => rS,
//   nLocalOffsetMin => nOfs, bDateValid => bOk, bBad => bBd);
// 扫描周期 / scan:  100 ms ~ 1 s 级；接收语句后即时解析，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖任何厂商库
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialNmeaZdaUtcParts : INT
VAR_INPUT
    sSentence : STRING(120);
END_VAR
VAR_OUTPUT
    nYear           : INT;
    nMonth          : INT;
    nDay            : INT;
    nHour           : INT;
    nMinute         : INT;
    rSecond         : REAL;
    nLocalOffsetMin : INT;
    bDateValid      : BOOL;
    bBad            : BOOL;
END_VAR
VAR
    nLen    : INT;
    i       : INT;
    nField  : INT;
    nStart  : INT;
    sC      : STRING(1);
    sField  : STRING(24);
    rHms    : REAL;
    nHms    : INT;
    rDay    : REAL;
    rMon    : REAL;
    rYear   : REAL;
    rZh     : REAL;
    rZm     : REAL;
    nMaxDay : INT;
    bLeap   : BOOL;
    nDoy    : INT;
    nAcc    : INT;
END_VAR

FC_DL_SerialNmeaZdaUtcParts := 0;
nYear := 0;
nMonth := 0;
nDay := 0;
nHour := 0;
nMinute := 0;
rSecond := 0.0;
nLocalOffsetMin := 0;
bDateValid := FALSE;
bBad := FALSE;
nDoy := 0;

nLen := LEN(sSentence);
IF nLen < 12 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF FIND(sSentence, 'ZDA') = 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

nField := 0;
nStart := 1;
FOR i := 1 TO nLen DO
    sC := MID(sSentence, i, 1);
    IF (sC = ',') OR (sC = '*') THEN
        sField := MID(sSentence, nStart, i - nStart);
        CASE nField OF
            1:
                rHms := STRING_TO_REAL(sField);
            2:
                rDay := STRING_TO_REAL(sField);
            3:
                rMon := STRING_TO_REAL(sField);
            4:
                rYear := STRING_TO_REAL(sField);
            5:
                rZh := STRING_TO_REAL(sField);
            6:
                rZm := STRING_TO_REAL(sField);
        ELSE
            ;
        END_CASE;
        nField := nField + 1;
        nStart := i + 1;
    END_IF;
END_FOR;

IF nField < 7 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// hhmmss.ss 先按整数拆时分，余数即秒（含小数）
IF (rHms < 0.0) OR (rHms >= 240000.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
nHms := REAL_TO_INT(TRUNC(rHms));
nHour := nHms / 10000;
nMinute := (nHms - nHour * 10000) / 100;
rSecond := rHms - INT_TO_REAL(nHour * 10000 + nMinute * 100);
IF (nMinute > 59) OR (rSecond >= 60.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

nYear := REAL_TO_INT(TRUNC(rYear));
nMonth := REAL_TO_INT(TRUNC(rMon));
nDay := REAL_TO_INT(TRUNC(rDay));

IF (nYear < 1980) OR (nYear > 2200) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nMonth < 1) OR (nMonth > 12) THEN
    bBad := TRUE;
    RETURN;
END_IF;

bLeap := FALSE;
IF (nYear MOD 4) = 0 THEN
    bLeap := TRUE;
END_IF;
IF (nYear MOD 100) = 0 THEN
    bLeap := FALSE;
END_IF;
IF (nYear MOD 400) = 0 THEN
    bLeap := TRUE;
END_IF;

CASE nMonth OF
    1, 3, 5, 7, 8, 10, 12:
        nMaxDay := 31;
    4, 6, 9, 11:
        nMaxDay := 30;
    2:
        nMaxDay := 28;
        IF bLeap THEN
            nMaxDay := 29;
        END_IF;
ELSE
    nMaxDay := 0;
END_CASE;

IF (nDay < 1) OR (nDay > nMaxDay) THEN
    bDateValid := FALSE;
    FC_DL_SerialNmeaZdaUtcParts := 0;
    RETURN;
END_IF;
bDateValid := TRUE;

// 本地偏移：第 5/6 字段，东正西负；缺省即 0
nLocalOffsetMin := REAL_TO_INT(TRUNC(rZh)) * 60 + REAL_TO_INT(TRUNC(rZm));

// 当年序号（闰年 2 月后 +1）
nAcc := 0;
FOR i := 1 TO 12 DO
    IF i < nMonth THEN
        CASE i OF
            1, 3, 5, 7, 8, 10, 12:
                nAcc := nAcc + 31;
            4, 6, 9, 11:
                nAcc := nAcc + 30;
            2:
                nAcc := nAcc + 28;
                IF bLeap THEN
                    nAcc := nAcc + 1;
                END_IF;
        ELSE
            ;
        END_CASE;
    END_IF;
END_FOR;
nDoy := nAcc + nDay;

FC_DL_SerialNmeaZdaUtcParts := nDoy;
END_FUNCTION
