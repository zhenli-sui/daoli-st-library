(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CsvFieldToReal
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : CSV 字段 → REAL。解析「符号 + 整数部分 + 小数点 + 小数部分」，
 *                         小数部分逐位累加后统一除以 10^n，避免逐位乘 0.1 带来的累积误差
 *                         （0.1 在二进制浮点里不可精确表示，10 次累加可差 1e-7 量级，
 *                         对配方称重这类场合足以让「等于目标值」的判定永远不成立）。
 *                         不支持科学计数法，遇到 'e'/'E' 置 bBad（现场配方表几乎不用）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 754-2019 二进制浮点表示与
 *                         RFC 4180 字段内容约定独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         仅 DINT 整型累加 + 一次 REAL 除法。
 * 接口约定 (Contract)   : nStart/nEnd 闭区间；整数部分超过 9 位或小数超过 6 位按量程截断
 *                         并置 bBad；无小数点时按整数处理；".5" 视为 0.5 合法。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aLine  : ARRAY[0..127] OF BYTE ｜ 整行缓冲
// [IN   ] nStart : INT ｜ 字段起始下标
// [IN   ] nEnd   : INT ｜ 字段结束下标（闭区间）
// [OUT  ] bEmpty : BOOL ｜ 字段无有效数字
// [OUT  ] bBad   : BOOL ｜ 非法字符 / 多个小数点 / 量程溢出
// [OUT  ] nIntDigits : INT ｜ 整数部分位数（诊断用）
// [OUT  ] nFracDigits: INT ｜ 小数部分位数
// [RET  ] 数值 : REAL ｜ 失败时为 0.0
// 计算口径 / formula: r = sign * (nIntPart + nFracPart / 10^nFracDigits)
// 调用示例 / usage: rW := FC_DL_CsvFieldToReal(aLine := aRow, nStart := anFS[3],
//   nEnd := anFE[3], bEmpty => bE, bBad => bB);
// 扫描周期 / scan:  FUNCTION 无状态；每行解析一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CsvFieldToReal : REAL
VAR_INPUT
    aLine  : ARRAY[0..127] OF BYTE;
    nStart : INT;
    nEnd   : INT;
END_VAR
VAR_OUTPUT
    bEmpty     : BOOL;
    bBad       : BOOL;
    nIntDigits : INT;
    nFracDigits: INT;
END_VAR
VAR
    i      : INT;
    nCh    : DINT;
    nInt   : DINT;
    nFrac  : DINT;
    nPow   : DINT;
    bNeg   : BOOL;
    bDot   : BOOL;
    bSeen  : BOOL;
    rVal   : REAL;
END_VAR

FC_DL_CsvFieldToReal := 0.0;
bEmpty := FALSE;
bBad := FALSE;
nIntDigits := 0;
nFracDigits := 0;
nInt := 0;
nFrac := 0;
nPow := 1;
bNeg := FALSE;
bDot := FALSE;
bSeen := FALSE;

IF (nStart < 0) OR (nEnd > 127) OR (nStart > nEnd) OR (nEnd < 0) THEN
    bEmpty := TRUE;
    RETURN;
END_IF;

FOR i := nStart TO nEnd DO
    nCh := BYTE_TO_DINT(aLine[i]);

    IF (nCh = 32) OR (nCh = 9) THEN
        (* 空白忽略 *)
    ELSIF (nCh = 43) OR (nCh = 45) THEN
        IF bSeen OR bDot THEN
            bBad := TRUE;
        ELSE
            bNeg := (nCh = 45);
        END_IF;
    ELSIF nCh = 46 THEN                        (* '.' *)
        IF bDot THEN
            bBad := TRUE;
        ELSE
            bDot := TRUE;
            bSeen := TRUE;
        END_IF;
    ELSIF (nCh >= 48) AND (nCh <= 57) THEN
        IF bDot THEN
            IF nFracDigits < 6 THEN
                nFrac := nFrac * 10 + (nCh - 48);
                nFracDigits := nFracDigits + 1;
            ELSE
                bBad := TRUE;                  (* 精度超出 1e-6，按截断处理 *)
            END_IF;
        ELSE
            IF nIntDigits < 9 THEN
                nInt := nInt * 10 + (nCh - 48);
                nIntDigits := nIntDigits + 1;
            ELSE
                bBad := TRUE;
            END_IF;
        END_IF;
        bSeen := TRUE;
    ELSE
        bBad := TRUE;                          (* 字母/千分位/科学计数法 *)
    END_IF;
END_FOR;

IF nIntDigits = 0 THEN
    IF nFracDigits = 0 THEN
        bEmpty := TRUE;
        RETURN;
    END_IF;
END_IF;

FOR i := 1 TO nFracDigits DO
    nPow := nPow * 10;
END_FOR;

rVal := DINT_TO_REAL(nInt);
IF nFracDigits > 0 THEN
    rVal := rVal + (DINT_TO_REAL(nFrac) / DINT_TO_REAL(nPow));
END_IF;

IF bNeg THEN
    rVal := -rVal;
END_IF;

FC_DL_CsvFieldToReal := rVal;

END_FUNCTION
