(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CsvLineSplit
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : CSV 单行字段切分。按 RFC 4180 处理「引号包裹的字段内允许逗号」、
 *                         「连续两个引号表示一个真引号」，输出每个字段在行缓冲中的起止下标。
 *                         现场最常见的坑是直接按逗号 split：一旦某列是带逗号的品名（如
 *                         "阀体, DN50"），后面所有列整体错位一列，配方/批次号就串了。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 4180 (Common Format and MIME Type
 *                         for CSV Files) 第 2 节文法独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         只用 BYTE 数组与 INT 下标，不依赖字符串库。
 * 接口约定 (Contract)   : 下标闭区间 [anFieldStart, anFieldEnd]，空字段满足 End = Start-1。
 *                         引号本身不计入区间（调用方拿去就是裸内容）。字段数 >16 置 bTrunc
 *                         并在第 16 个截断；引号未闭合返回 0 并置 bBadQuoting。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aLine        : ARRAY[0..127] OF BYTE ｜ 一行原始字节（不含 CR/LF）
// [IN   ] nLen         : INT ｜ 有效长度 0..128
// [OUT  ] anFieldStart : ARRAY[0..15] OF INT ｜ 各字段起始下标
// [OUT  ] anFieldEnd   : ARRAY[0..15] OF INT ｜ 各字段结束下标（闭区间）
// [OUT  ] nFields      : INT ｜ 字段数（含空字段）
// [OUT  ] bBadQuoting  : BOOL ｜ 引号未闭合（行被截断或被逗号污染）
// [OUT  ] bTrunc       : BOOL ｜ 字段数超过 16 已截断
// [RET  ] 字段数 : INT ｜ 引号异常时为 0
// 计算口径 / formula: 状态机 normal / quoted；quoted 内 ',' 不分割，'""' 折叠为一个引号字符
// 调用示例 / usage: n := FC_DL_CsvLineSplit(aLine := aRow, nLen := nRowLen,
//   anFieldStart => anFS, anFieldEnd => anFE, nFields => nF, bBadQuoting => bQ);
//   IF NOT bQ THEN FOR k := 0 TO nF-1 DO 用 anFS[k]..anFE[k] 取值 END_FOR END_IF
// 扫描周期 / scan:  FUNCTION 无状态；每收到一整行调用一次（建议在行结束沿之后）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CsvLineSplit : INT
VAR_INPUT
    aLine : ARRAY[0..127] OF BYTE;
    nLen  : INT;
END_VAR
VAR_OUTPUT
    anFieldStart : ARRAY[0..15] OF INT;
    anFieldEnd   : ARRAY[0..15] OF INT;
    nFields      : INT;
    bBadQuoting  : BOOL;
    bTrunc       : BOOL;
END_VAR
VAR
    i        : INT;
    nCh      : DINT;
    nF       : INT;
    bInField : BOOL;
    bInQuote : BOOL;
    bAfterSep: BOOL;
END_VAR

FC_DL_CsvLineSplit := 0;
nFields := 0;
bBadQuoting := FALSE;
bTrunc := FALSE;
nF := 0;
bInField := FALSE;
bInQuote := FALSE;
bAfterSep := TRUE;                             (* 行首视作刚分隔过 *)

(* 初始化输出区间，避免上层读到上周期残留 *)
FOR i := 0 TO 15 DO
    anFieldStart[i] := 0;
    anFieldEnd[i] := -1;
END_FOR;

IF (nLen <= 0) OR (nLen > 128) THEN
    RETURN;
END_IF;

i := 0;
WHILE i < nLen DO
    nCh := BYTE_TO_DINT(aLine[i]);

    IF bInQuote THEN
        IF nCh = 34 THEN                        (* '"' *)
            IF (i + 1 < nLen) AND (BYTE_TO_DINT(aLine[i + 1]) = 34) THEN
                i := i + 1;                     (* 折叠转义引号，仍属本字段 *)
            ELSE
                bInQuote := FALSE;
                IF nF <= 15 THEN
                    anFieldEnd[nF] := i - 1;    (* 收尾引号不计入区间 *)
                END_IF;
            END_IF;
        END_IF;
    ELSE
        IF nCh = 34 THEN                        (* 字段起始引号 *)
            IF NOT bInField THEN
                IF nF <= 15 THEN
                    anFieldStart[nF] := i + 1;
                ELSE
                    bTrunc := TRUE;
                END_IF;
                bInField := TRUE;
            END_IF;
            bInQuote := TRUE;
        ELSIF nCh = 44 THEN                     (* ',' *)
            IF bInField THEN
                IF nF <= 15 THEN
                    anFieldEnd[nF] := i - 1;
                END_IF;
            ELSE
                IF nF <= 15 THEN
                    anFieldStart[nF] := i;
                    anFieldEnd[nF] := i - 1;    (* 空字段 *)
                ELSE
                    bTrunc := TRUE;
                END_IF;
            END_IF;
            nF := nF + 1;
            bInField := FALSE;
            bAfterSep := TRUE;
        ELSE
            IF NOT bInField THEN
                IF nF <= 15 THEN
                    anFieldStart[nF] := i;
                ELSE
                    bTrunc := TRUE;
                END_IF;
                bInField := TRUE;
            END_IF;
            bAfterSep := FALSE;
        END_IF;
    END_IF;

    i := i + 1;
END_WHILE;

IF bInQuote THEN
    bBadQuoting := TRUE;
    nFields := 0;
    FC_DL_CsvLineSplit := 0;
    RETURN;
END_IF;

IF bInField THEN
    IF nF <= 15 THEN
        anFieldEnd[nF] := nLen - 1;
    END_IF;
    nF := nF + 1;
ELSIF bAfterSep THEN
    (* 行尾分隔符 → 补一个空字段，与 "a," 有两列的口径一致 *)
    IF nF <= 15 THEN
        anFieldStart[nF] := nLen;
        anFieldEnd[nF] := nLen - 1;
    ELSE
        bTrunc := TRUE;
    END_IF;
    nF := nF + 1;
END_IF;

IF nF > 16 THEN
    nF := 16;
    bTrunc := TRUE;
END_IF;

nFields := nF;
FC_DL_CsvLineSplit := nF;

END_FUNCTION
