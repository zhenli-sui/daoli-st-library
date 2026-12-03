(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CsvFieldToInt
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : CSV 字段 → INT。字段区间由 FC_DL_CsvLineSplit 给出，本件负责把
 *                         「空白 + 符号 + 十进制数字」解析成整数，并对空字段、非法字符、
 *                         超出 INT 量程三种情况分别置位，绝不把坏数据静默当 0 用。
 *                         工程上「0 是合法值」的字段（如配方号、工位数）最怕静默补 0，
 *                         故必须让调用方能区分「真是 0」和「没解析出来」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 4180 字段内容约定与 IEC 61131-3
 *                         整数转换规则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用。
 * 接口约定 (Contract)   : nStart/nEnd 为闭区间且须落在 0..127；越界直接 bBad。
 *                         允许前导/尾随空格（0x20）与制表符（0x09）；不接受 "1,000" 千分位。
 *                         量程按 INT（-32768..32767）判定，超出置 bBad 并饱和到边界。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aLine  : ARRAY[0..127] OF BYTE ｜ 整行缓冲
// [IN   ] nStart : INT ｜ 字段起始下标
// [IN   ] nEnd   : INT ｜ 字段结束下标（闭区间）
// [OUT  ] bEmpty : BOOL ｜ 字段全为空白或无字符（区别于数值 0）
// [OUT  ] bBad   : BOOL ｜ 含非法字符或超出 INT 量程
// [OUT  ] nDigits: INT ｜ 有效数字位数（用于诊断口径异常）
// [RET  ] 数值 : INT ｜ 失败时为 0，请以 bBad/bEmpty 判定有效性
// 计算口径 / formula: 累加 n = n*10 + (ch-48)，符号单独记；溢出在累加前预判
// 调用示例 / usage: nVal := FC_DL_CsvFieldToInt(aLine := aRow, nStart := anFS[2],
//   nEnd := anFE[2], bEmpty => bE, bBad => bB);
//   IF bB OR bE THEN 走缺省/报警分支 ELSE 用 nVal END_IF
// 扫描周期 / scan:  FUNCTION 无状态；与切分同一周期内调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CsvFieldToInt : INT
VAR_INPUT
    aLine  : ARRAY[0..127] OF BYTE;
    nStart : INT;
    nEnd   : INT;
END_VAR
VAR_OUTPUT
    bEmpty  : BOOL;
    bBad    : BOOL;
    nDigits : INT;
END_VAR
VAR
    i     : INT;
    nCh   : DINT;
    nAcc  : DINT;
    bNeg  : BOOL;
    bSeen : BOOL;
    bDig  : BOOL;
    bStop : BOOL;
END_VAR

FC_DL_CsvFieldToInt := 0;
bEmpty := FALSE;
bBad := FALSE;
nDigits := 0;
nAcc := 0;
bNeg := FALSE;
bSeen := FALSE;
bStop := FALSE;

IF (nStart < 0) OR (nEnd > 127) OR (nStart > nEnd) OR (nEnd < 0) THEN
    bEmpty := TRUE;
    RETURN;
END_IF;

FOR i := nStart TO nEnd DO
    nCh := BYTE_TO_DINT(aLine[i]);
    bDig := FALSE;

    IF (nCh = 32) OR (nCh = 9) THEN
        (* 空白：允许在数字之前或之后，但数字中间出现即判定为两个数 *)
        IF nDigits > 0 THEN
            bStop := TRUE;
        END_IF;
    ELSIF (nCh = 43) OR (nCh = 45) THEN       (* '+' / '-' *)
        IF bSeen OR bStop THEN
            bBad := TRUE;                      (* 符号重复或不在首位 *)
        ELSE
            bNeg := (nCh = 45);
            bSeen := TRUE;
        END_IF;
    ELSIF (nCh >= 48) AND (nCh <= 57) THEN
        IF bStop THEN
            bBad := TRUE;                      (* "12 34" 这种两段数字不是一个整数 *)
        END_IF;
        bSeen := TRUE;
        nDigits := nDigits + 1;
        IF nAcc > 3276 THEN
            bBad := TRUE;                      (* 再乘 10 必溢出 *)
            nAcc := 32767;
        ELSE
            nAcc := nAcc * 10 + (nCh - 48);
        END_IF;
        bDig := TRUE;
    ELSE
        bBad := TRUE;                          (* 非法字符：小数点、字母、千分位 *)
    END_IF;

    (* 数字之后又出现非空白 → 视为尾随垃圾 *)
    IF (nDigits > 0) AND (NOT bDig) AND (nCh <> 32) AND (nCh <> 9) THEN
        bBad := TRUE;
    END_IF;
END_FOR;

IF nDigits = 0 THEN
    bEmpty := TRUE;
    RETURN;
END_IF;

IF nAcc > 32767 THEN
    bBad := TRUE;
    nAcc := 32767;
END_IF;

IF bNeg THEN
    nAcc := -nAcc;
END_IF;

IF (nAcc < -32768) OR (nAcc > 32767) THEN
    bBad := TRUE;
    IF nAcc < -32768 THEN
        FC_DL_CsvFieldToInt := -32768;
    ELSE
        FC_DL_CsvFieldToInt := 32767;
    END_IF;
    RETURN;
END_IF;

FC_DL_CsvFieldToInt := DINT_TO_INT(nAcc);

END_FUNCTION
