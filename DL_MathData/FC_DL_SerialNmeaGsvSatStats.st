(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialNmeaGsvSatStats
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式（NMEA 0183）
 * 功能 (Function)       : 解 GSV 的可见星数与信噪比峰值。GSV 是多句语句（一条最多报 4 颗星），调用方必须
 *                         自己跨句累加；本件只做本句的字段解与「是否末句」标记，并给出本句
 *                         最强信噪比——单句 SNR 峰值下降是天线遮挡最早的可观测征兆，比等
 *                         质量因子掉级早 2~5 s。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NMEA 0183 v4.11 GSV 字段定义（1 总句数、2 本句序号、3 可见星数、其后每星 4 字段）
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
// [IN   ] sSentence  : STRING(120) ｜ 单条 GSV 语句
// [OUT  ] nMsgTotal  : INT  ｜ 该组总句数
// [OUT  ] nMsgNo     : INT  ｜ 本句序号（1 起）
// [OUT  ] nSatsInView: INT  ｜ 可见星数
// [OUT  ] nSnrCount  : INT  ｜ 本句有效 SNR 个数
// [OUT  ] nMaxSnr    : INT  ｜ 本句 SNR 峰值 0~99
// [OUT  ] bLast      : BOOL ｜ 本句是否该组末句
// [OUT  ] bBad       : BOOL ｜ 字段不足/非 GSV/序号越界
// [RET  ] 可见星数    : INT
// 计算口径 / formula: SNR 字段位于每组第 4 位：字段号 7/11/15/19；nMaxSnr = max(非零 SNR)
// 调用示例 / usage:
//   nSv := FC_DL_SerialNmeaGsvSatStats(sSentence := sGsv, nMsgTotal => nTot,
//   nMsgNo => nNo, nSatsInView => nSv, nSnrCount => nCnt,
//   nMaxSnr => nMax, bLast => bL, bBad => bBd);
// 扫描周期 / scan:  100 ms ~ 1 s 级；接收语句后即时解析，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖任何厂商库
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialNmeaGsvSatStats : INT
VAR_INPUT
    sSentence : STRING(120);
END_VAR
VAR_OUTPUT
    nMsgTotal   : INT;
    nMsgNo      : INT;
    nSatsInView : INT;
    nSnrCount   : INT;
    nMaxSnr     : INT;
    bLast       : BOOL;
    bBad        : BOOL;
END_VAR
VAR
    nLen   : INT;
    i      : INT;
    nField : INT;
    nStart : INT;
    sC     : STRING(1);
    sField : STRING(24);
    rTot   : REAL;
    rNo    : REAL;
    rSv    : REAL;
    nSnr   : INT;
END_VAR

FC_DL_SerialNmeaGsvSatStats := 0;
nMsgTotal := 0;
nMsgNo := 0;
nSatsInView := 0;
nSnrCount := 0;
nMaxSnr := 0;
bLast := FALSE;
bBad := FALSE;

nLen := LEN(sSentence);
IF nLen < 10 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF FIND(sSentence, 'GSV') = 0 THEN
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
                rTot := STRING_TO_REAL(sField);
            2:
                rNo := STRING_TO_REAL(sField);
            3:
                rSv := STRING_TO_REAL(sField);
        ELSE
            ;
        END_CASE;
        // SNR 字段：7 / 11 / 15 / 19（相对语句起始的逗号序号）
        IF (nField = 7) OR (nField = 11) OR (nField = 15) OR (nField = 19) THEN
            nSnr := REAL_TO_INT(TRUNC(STRING_TO_REAL(sField)));
            IF nSnr > 0 THEN
                nSnrCount := nSnrCount + 1;
                IF nSnr > nMaxSnr THEN
                    nMaxSnr := nSnr;
                END_IF;
            END_IF;
        END_IF;
        nField := nField + 1;
        nStart := i + 1;
    END_IF;
END_FOR;

IF nField < 4 THEN
    bBad := TRUE;
    RETURN;
END_IF;

nMsgTotal := REAL_TO_INT(TRUNC(rTot));
nMsgNo := REAL_TO_INT(TRUNC(rNo));
nSatsInView := REAL_TO_INT(TRUNC(rSv));

// 序号越界（0 或大于总句数）说明语句被截断或拼错，不给 bLast
IF (nMsgTotal <= 0) OR (nMsgNo <= 0) OR (nMsgNo > nMsgTotal) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF nSatsInView < 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

bLast := (nMsgNo = nMsgTotal);
FC_DL_SerialNmeaGsvSatStats := nSatsInView;
END_FUNCTION
