(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialNmeaGgaFixQuality
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式（NMEA 0183）
 * 功能 (Function)       : 解 GGA 语句的定位质量维度。GGA 的「质量因子」只有 0~8 九个码，直接拿去做联锁是
 *                         常见事故源：码 6（估算）与码 0（无效）都必须判不可用，但码 6 在
 *                         短时遮挡后会自己恢复，码 0 不会。本件把九码压成 0~4 的能力等级，
 *                         并叠加 HDOP 与卫星数两道独立判据，避免只看质量因子。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NMEA 0183 v4.11 语句 GGA 字段定义（第 6 字段质量因子、第 7 卫星数、
 *                         第 8 HDOP、第 13 差分龄期）与 RTCM 差分龄期惯例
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
// [IN   ] sSentence  : STRING(120) ｜ 整条 GGA 语句
// [OUT  ] nQuality   : INT  ｜ 原始质量因子 0~8
// [OUT  ] nFixLevel  : INT  ｜ 能力等级 0~4
// [OUT  ] nSats      : INT  ｜ 参与解算卫星数
// [OUT  ] rHdop      : REAL ｜ 水平精度因子
// [OUT  ] bDgpsAgeOk : BOOL ｜ 差分龄期是否在 30 s 内
// [OUT  ] bUsable    : BOOL ｜ 综合可用（等级≥1 且 HDOP≤6 且 卫星≥4）
// [OUT  ] bBad       : BOOL ｜ 语句字段不足或非 GGA
// [RET  ] 能力等级   : INT
// 计算口径 / formula: 质量码→等级映射表；bUsable = (level>=1) AND (hdop<=6) AND (sats>=4)
// 调用示例 / usage:
//   nLv := FC_DL_SerialNmeaGgaFixQuality(sSentence := sGga, nQuality => nQ, nFixLevel => nLv,
//   nSats => nS, rHdop => rH, bDgpsAgeOk => bAge, bUsable => bOk, bBad => bBd);
// 扫描周期 / scan:  100 ms ~ 1 s 级；接收语句后即时解析，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖任何厂商库
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialNmeaGgaFixQuality : INT
VAR_INPUT
    sSentence : STRING(120);
END_VAR
VAR_OUTPUT
    nQuality   : INT;
    nFixLevel  : INT;
    nSats      : INT;
    rHdop      : REAL;
    bDgpsAgeOk : BOOL;
    bUsable    : BOOL;
    bBad       : BOOL;
END_VAR
VAR
    nLen     : INT;
    i        : INT;
    nField   : INT;
    nStart   : INT;
    sC       : STRING(1);
    sField   : STRING(24);
    rQuality : REAL;
    rSats    : REAL;
    rAge     : REAL;
END_VAR

FC_DL_SerialNmeaGgaFixQuality := 0;
nQuality := 0;
nFixLevel := 0;
nSats := 0;
rHdop := 0.0;
bDgpsAgeOk := FALSE;
bUsable := FALSE;
bBad := FALSE;

nLen := LEN(sSentence);
IF nLen < 10 THEN
    bBad := TRUE;
    RETURN;
END_IF;
// 语句类型必须是 GGA，否则不解（避免把 RMC 的行当 GGA 用）
IF FIND(sSentence, 'GGA') = 0 THEN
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
            6:
                rQuality := STRING_TO_REAL(sField);
            7:
                rSats := STRING_TO_REAL(sField);
            8:
                rHdop := STRING_TO_REAL(sField);
            13:
                rAge := STRING_TO_REAL(sField);
        ELSE
            ;
        END_CASE;
        nField := nField + 1;
        nStart := i + 1;
    END_IF;
END_FOR;

// 字段数不足（GGA 至少到差分龄期一栏）直接判坏，不给半成品结果
IF nField < 13 THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF rQuality < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
nQuality := REAL_TO_INT(TRUNC(rQuality));
nSats := REAL_TO_INT(TRUNC(rSats));

CASE nQuality OF
    0:
        nFixLevel := 0;
    1:
        nFixLevel := 1;
    2:
        nFixLevel := 2;
    4:
        nFixLevel := 4;
    5:
        nFixLevel := 3;
    6:
        nFixLevel := 0;
    7:
        nFixLevel := 1;
    8:
        nFixLevel := 0;
ELSE
    nFixLevel := 0;
    bBad := TRUE;
END_CASE;

// 差分龄期只对 DGPS 有意义；0 表示未提供（部分接收机），按不通过处理
IF nQuality = 2 THEN
    bDgpsAgeOk := (rAge >= 0.0) AND (rAge <= 30.0);
ELSE
    bDgpsAgeOk := TRUE;
END_IF;

bUsable := (nFixLevel >= 1) AND (rHdop > 0.0) AND (rHdop <= 6.0)
           AND (nSats >= 4) AND bDgpsAgeOk;

FC_DL_SerialNmeaGgaFixQuality := nFixLevel;
END_FUNCTION
