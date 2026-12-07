(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialNmeaGllPositionValid
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式（NMEA 0183）
 * 功能 (Function)       : 解 GLL 的定位有效性与模式等级。GLL 是最短的位置句，常被拿来替代 RMC 省字段，
 *                         但它同时带「状态位」和「定位模式」两个维度：状态 A 而模式 N（无解）是
 *                         真实存在的组合（冷启动首帧）。只判状态位会把无解帧当有效位置写入
 *                         电子海图。本件两维齐判，并对经纬度做取值域核验。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NMEA 0183 v4.11 GLL 字段定义（1 纬度、2 N/S、3 经度、4 E/W、5 UTC、6 状态、7 模式）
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
// [IN   ] sSentence  : STRING(120) ｜ 整条 GLL 语句
// [OUT  ] rLatDeg    : REAL ｜ 纬度（十进制度，南负）
// [OUT  ] rLonDeg    : REAL ｜ 经度（十进制度，西负）
// [OUT  ] nModeLevel : INT  ｜ 0 无解 1 估算 2 自主 3 差分
// [OUT  ] bValid     : BOOL ｜ 位置可用
// [OUT  ] bBad       : BOOL ｜ 字段不足/非 GLL/超域
// [RET  ] 模式等级    : INT
// 计算口径 / formula: ddmm.mmmm 拆度分后 deg+min/60；纬度 |≤90|、经度 |≤180|
// 调用示例 / usage:
//   nLv := FC_DL_SerialNmeaGllPositionValid(sSentence := sGll, rLatDeg => rLat,
//   rLonDeg => rLon, nModeLevel => nLv, bValid => bOk, bBad => bBd);
// 扫描周期 / scan:  100 ms ~ 1 s 级；接收语句后即时解析，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖任何厂商库
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialNmeaGllPositionValid : INT
VAR_INPUT
    sSentence : STRING(120);
END_VAR
VAR_OUTPUT
    rLatDeg    : REAL;
    rLonDeg    : REAL;
    nModeLevel : INT;
    bValid     : BOOL;
    bBad       : BOOL;
END_VAR
VAR
    nLen    : INT;
    i       : INT;
    nField  : INT;
    nStart  : INT;
    sC      : STRING(1);
    sField  : STRING(24);
    sLat    : STRING(20);
    sNs     : STRING(2);
    sLon    : STRING(20);
    sEw     : STRING(2);
    sStat   : STRING(2);
    sMode   : STRING(2);
    rLat    : REAL;
    rLon    : REAL;
    nDot    : INT;
    nIntLen : INT;
    nDiv    : INT;
    nDeg    : INT;
    rMin    : REAL;
END_VAR

FC_DL_SerialNmeaGllPositionValid := 0;
rLatDeg := 0.0;
rLonDeg := 0.0;
nModeLevel := 0;
bValid := FALSE;
bBad := FALSE;

nLen := LEN(sSentence);
IF nLen < 12 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF FIND(sSentence, 'GLL') = 0 THEN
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
                sLat := sField;
            2:
                sNs := sField;
            3:
                sLon := sField;
            4:
                sEw := sField;
            6:
                sStat := sField;
            7:
                sMode := sField;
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

// --- 纬度 ---
IF LEN(sLat) < 5 THEN
    bBad := TRUE;
    RETURN;
END_IF;
rLat := STRING_TO_REAL(sLat);
nDot := FIND(sLat, '.');
IF nDot = 0 THEN
    nIntLen := LEN(sLat);
ELSE
    nIntLen := nDot - 1;
END_IF;
nDeg := REAL_TO_INT(TRUNC(rLat)) / 100;
rMin := rLat - INT_TO_REAL(nDeg * 100);
IF (rMin < 0.0) OR (rMin >= 60.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
rLatDeg := INT_TO_REAL(nDeg) + rMin / 60.0;
IF sNs = 'S' THEN
    rLatDeg := -rLatDeg;
ELSIF sNs = 'N' THEN
    ;
ELSE
    bBad := TRUE;
    RETURN;
END_IF;

// --- 经度 ---
IF LEN(sLon) < 6 THEN
    bBad := TRUE;
    RETURN;
END_IF;
rLon := STRING_TO_REAL(sLon);
nDot := FIND(sLon, '.');
IF nDot = 0 THEN
    nIntLen := LEN(sLon);
ELSE
    nIntLen := nDot - 1;
END_IF;
nDeg := REAL_TO_INT(TRUNC(rLon)) / 100;
rMin := rLon - INT_TO_REAL(nDeg * 100);
IF (rMin < 0.0) OR (rMin >= 60.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
rLonDeg := INT_TO_REAL(nDeg) + rMin / 60.0;
IF sEw = 'W' THEN
    rLonDeg := -rLonDeg;
ELSIF sEw = 'E' THEN
    ;
ELSE
    bBad := TRUE;
    RETURN;
END_IF;

// 取值域：纬度 ±90、经度 ±180
IF (rLatDeg < -90.0) OR (rLatDeg > 90.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rLonDeg < -180.0) OR (rLonDeg > 180.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF sStat = 'A' THEN
    ;
ELSIF sStat = 'V' THEN
    nModeLevel := 0;
    bValid := FALSE;
    FC_DL_SerialNmeaGllPositionValid := 0;
    RETURN;
ELSE
    bBad := TRUE;
    RETURN;
END_IF;

IF sMode = 'D' THEN
    nModeLevel := 3;
ELSIF sMode = 'A' THEN
    nModeLevel := 2;
ELSIF sMode = 'E' THEN
    nModeLevel := 1;
ELSIF sMode = 'N' THEN
    nModeLevel := 0;
ELSE
    nModeLevel := 0;
END_IF;

bValid := (nModeLevel >= 1);
FC_DL_SerialNmeaGllPositionValid := nModeLevel;
END_FUNCTION
