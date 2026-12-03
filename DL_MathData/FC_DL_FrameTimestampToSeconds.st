(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameTimestampToSeconds
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 报文时间戳字段 → 当日秒数。设备回传的时间多为 "HH:MM:SS"
 *                         或 "HHMMSS" 两种写法，用于把不同节点的记录排到同一条
 *                         时间轴上（跨零点由上层补日期）。逐位解析并做范围校验，
 *                         不合法的 "25:99:99" 一律判 bBad，不折算出奇怪的秒数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 8601 时刻表示法与
 *                         设备手册常见 HH:MM:SS / HHMMSS 两种时戳写法独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 接受 HH:MM:SS、HH:MM、HHMMSS、HHMM、HH；冒号可省可混。
 *                         出现小数点（毫秒）时只取整数秒部分（其后字符不再参与）。
 *                         位数不属于上述集合即 bBad；时≥24、分≥60、秒≥60 置 bRange。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aField : ARRAY[0..15] OF BYTE ｜ 时间戳字段缓冲
// [IN   ] nLen   : INT ｜ 字段长度
// [OUT  ] bBad   : BOOL ｜ 含非数字字符或数字位数非法
// [OUT  ] bRange : BOOL ｜ 数值超出时/分/秒合法范围
// [OUT  ] nDigits: INT ｜ 收集到的数字位数（2/4/6）
// [RET  ] 当日秒数 : INT ｜ 0..86399，失败为 -1
// 计算口径 / formula: sec = HH*3600 + MM*60 + SS；"HH:MM" 时 SS 按 0
// 调用示例 / usage: nSec := FC_DL_FrameTimestampToSeconds(aField := aTs, nLen := 8,
//   bBad => bB, bRange => bR); IF (NOT bB) AND (NOT bR) THEN 入时间轴 END_IF
// 扫描周期 / scan:  FUNCTION 无状态；每帧一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FrameTimestampToSeconds : INT
VAR_INPUT
    aField : ARRAY[0..15] OF BYTE;
    nLen   : INT;
END_VAR
VAR_OUTPUT
    bBad    : BOOL;
    bRange  : BOOL;
    nDigits : INT;
END_VAR
VAR
    i     : INT;
    nCh   : DINT;
    anDig : ARRAY[0..5] OF INT;
    bFrac : BOOL;
    nH    : INT;
    nM    : INT;
    nS    : INT;
    nRet  : INT;
END_VAR

FC_DL_FrameTimestampToSeconds := -1;
bBad := FALSE;
bRange := FALSE;
nDigits := 0;
bFrac := FALSE;
nH := 0;
nM := 0;
nS := 0;

IF (nLen <= 0) OR (nLen > 16) THEN
    bBad := TRUE;
    RETURN;
END_IF;

FOR i := 0 TO 5 DO
    anDig[i] := 0;
END_FOR;

FOR i := 0 TO nLen - 1 DO
    nCh := BYTE_TO_DINT(aField[i]);
    IF (nCh >= 48) AND (nCh <= 57) THEN
        IF NOT bFrac THEN
            IF nDigits < 6 THEN
                anDig[nDigits] := DINT_TO_INT(nCh - 48);
                nDigits := nDigits + 1;
            ELSE
                bBad := TRUE;                  (* 超过 6 位：不是时:分:秒 *)
            END_IF;
        END_IF;
    ELSIF (nCh = 58) OR (nCh = 9) OR (nCh = 32) THEN
        (* 分隔符，忽略 *)
    ELSIF nCh = 46 THEN                        (* '.' 之后为毫秒，忽略 *)
        bFrac := TRUE;
    ELSE
        bBad := TRUE;
    END_IF;
END_FOR;

IF (nDigits <> 2) AND (nDigits <> 4) AND (nDigits <> 6) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF nDigits >= 2 THEN
    nH := anDig[0] * 10 + anDig[1];
END_IF;
IF nDigits >= 4 THEN
    nM := anDig[2] * 10 + anDig[3];
END_IF;
IF nDigits >= 6 THEN
    nS := anDig[4] * 10 + anDig[5];
END_IF;

IF (nH > 23) OR (nM > 59) OR (nS > 59) THEN
    bRange := TRUE;
    RETURN;
END_IF;

nRet := nH * 3600 + nM * 60 + nS;
IF nRet > 86399 THEN
    bRange := TRUE;
    nRet := -1;
END_IF;

FC_DL_FrameTimestampToSeconds := nRet;

END_FUNCTION
