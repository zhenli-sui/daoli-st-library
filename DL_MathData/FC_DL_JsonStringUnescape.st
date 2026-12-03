(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonStringUnescape
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : JSON 字符串值转义还原。把 \" \\ \/ \b \f \n \r \t 还原为对应
 *                         字节，把 \uXXXX 在 U+0000..U+007F 范围内还原为单字节，超出
 *                         ASCII 的码位输出 '?' 并置 bNonAscii（PLC 侧普遍不做 UTF-8
 *                         多字节渲染，强行输出会把 HMI 的字符串长度算错）。
 *                         与 FC_DL_JsonKeyFind 配套：先定位区间，再还原内容。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259 第 7 节字符串转义表与
 *                         ISO/IEC 10646 码位定义独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         十六进制按位解析，不用字符串库。
 * 接口约定 (Contract)   : 输出容量按 nLen 预判，不足置 bOverflow 并返回已写长度；
 *                         悬空反斜杠或非法转义符置 bBad 并按字面输出该字符。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aIn   : ARRAY[0..255] OF BYTE ｜ 含转义的原始文本
// [IN   ] nLen  : INT ｜ 有效长度
// [IN_OUT] aOut : ARRAY[0..255] OF BYTE ｜ 还原结果（容量须 ≥ nLen）
// [OUT  ] bBad  : BOOL ｜ 悬空 \ 或未识别转义
// [OUT  ] bOverflow : BOOL ｜ 输出容量不足
// [OUT  ] bNonAscii : BOOL ｜ 出现 \u0080 及以上码位
// [RET  ] 输出字节数 : INT
// 计算口径 / formula: 逐字节扫描，遇 0x5C 读下一字节查表；\u 读 4 位十六进制
// 调用示例 / usage: nOut := FC_DL_JsonStringUnescape(aIn := aVal, nLen := nE-nS+1,
//   aOut := aPlain, bBad => bB);  // aPlain[0..nOut-1] 为内容
// 扫描周期 / scan:  FUNCTION 无状态；每字段一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonStringUnescape : INT
VAR_INPUT
    aIn  : ARRAY[0..255] OF BYTE;
    nLen : INT;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..255] OF BYTE;
END_VAR
VAR_OUTPUT
    bBad      : BOOL;
    bOverflow : BOOL;
    bNonAscii : BOOL;
END_VAR
VAR
    i     : INT;
    nOut  : INT;
    nCh   : DINT;
    nEsc  : DINT;
    nCode : DINT;
    k     : INT;
    nHex  : DINT;
    bGood : BOOL;
END_VAR

FC_DL_JsonStringUnescape := 0;
bBad := FALSE;
bOverflow := FALSE;
bNonAscii := FALSE;
nOut := 0;

IF (nLen <= 0) OR (nLen > 256) THEN
    RETURN;
END_IF;

i := 0;
WHILE i < nLen DO
    nCh := BYTE_TO_DINT(aIn[i]);

    IF nCh <> 92 THEN                          (* 非反斜杠，原样输出 *)
        IF nOut <= 255 THEN
            aOut[nOut] := aIn[i];
            nOut := nOut + 1;
        ELSE
            bOverflow := TRUE;
            i := nLen;
        END_IF;
        i := i + 1;
    ELSE
        (* 转义序列 *)
        IF (i + 1) >= nLen THEN
            bBad := TRUE;
            i := nLen;
        ELSE
            nEsc := BYTE_TO_DINT(aIn[i + 1]);
            bGood := TRUE;
            IF nEsc = 34 THEN
                aOut[nOut] := 34;
            ELSIF nEsc = 92 THEN
                aOut[nOut] := 92;
            ELSIF nEsc = 47 THEN
                aOut[nOut] := 47;
            ELSIF nEsc = 98 THEN
                aOut[nOut] := 8;
            ELSIF nEsc = 102 THEN
                aOut[nOut] := 12;
            ELSIF nEsc = 110 THEN
                aOut[nOut] := 10;
            ELSIF nEsc = 114 THEN
                aOut[nOut] := 13;
            ELSIF nEsc = 116 THEN
                aOut[nOut] := 9;
            ELSIF nEsc = 117 THEN              (* \uXXXX *)
                IF (i + 5) < nLen THEN
                    nCode := 0;
                    FOR k := 0 TO 3 DO
                        nHex := BYTE_TO_DINT(aIn[i + 2 + k]);
                        IF (nHex >= 48) AND (nHex <= 57) THEN
                            nCode := nCode * 16 + (nHex - 48);
                        ELSIF (nHex >= 65) AND (nHex <= 70) THEN
                            nCode := nCode * 16 + (nHex - 55);
                        ELSIF (nHex >= 97) AND (nHex <= 102) THEN
                            nCode := nCode * 16 + (nHex - 87);
                        ELSE
                            bBad := TRUE;
                            nCode := 63;
                        END_IF;
                    END_FOR;
                    IF nCode > 127 THEN
                        bNonAscii := TRUE;
                        nCode := 63;
                    END_IF;
                    IF nCode < 0 THEN
                        nCode := 63;
                    END_IF;
                    aOut[nOut] := DINT_TO_BYTE(nCode);
                    i := i + 4;                 (* 额外吞掉 4 位十六进制 *)
                ELSE
                    bBad := TRUE;
                    aOut[nOut] := 63;
                END_IF;
            ELSE
                bBad := TRUE;                   (* 未识别转义：保留被转义字符 *)
                aOut[nOut] := aIn[i + 1];
            END_IF;
            IF bGood THEN
                nOut := nOut + 1;
            END_IF;
            i := i + 2;
        END_IF;
    END_IF;
END_WHILE;

IF nOut > 256 THEN
    nOut := 256;
    bOverflow := TRUE;
END_IF;

FC_DL_JsonStringUnescape := nOut;

END_FUNCTION
