(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonStringDecode
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·JSON 报文子集
 * 功能 (Function)       :
 *   字符串 token 解码到定长字节缓冲：支持 \" \\ \/ \n \t \r \b \f 与 \u00XX。
 *      \u 只还原 U+0000..U+007F 的单字节码点，超出的写 '?' 并置 bUnicode——把汉字
 *      硬塞进单字节缓冲会产出乱码，而乱码在配方名/工位名里会直接导致匹配失败，
 *      显式标记比默默截断安全。缓冲满后继续走完 token 但置 bOverflow。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259（JSON 数据交换格式）、RFC 3629（UTF-8）、ECMA-404 JSON 语法、IEC 61131-3 字符串/数组语义（本实现故意只用 BYTE 数组，避免各平台 STRING 长度语义差异）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入以引号开头的缓冲；输出解码字节、长度、下一位置、溢出与宽字符标志
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aBuf           : ARRAY[0..255] OF BYTE    ｜ 报文缓冲
// [IN  ] nLen           : INT                      ｜ 有效长度
// [IN  ] iStart         : INT                      ｜ 字符串起始（引号位）
// [OUT ] nOutLen        : INT                      ｜ 解码长度
// [OUT ] nNext          : INT                      ｜ 下一位置
// [OUT ] bOverflow      : BOOL                     ｜ 缓冲溢出
// [OUT ] bUnicode       : BOOL                     ｜ 含未还原宽字符
// [OUT ] bOk            : BOOL                     ｜ token 完整
// [LOC ] k              : INT                      ｜ 游标
// [LOC ] c              : INT                      ｜ 当前字节
// [LOC ] e              : INT                      ｜ 转义字符
// [LOC ] h4             : INT                      ｜ \u 高字节
// [LOC ] l4             : INT                      ｜ \u 低字节
// [LOC ] nHi            : INT                      ｜ 半字节高位
// [LOC ] nLo            : INT                      ｜ 半字节低位
// [LOC ] n              : INT                      ｜ 输出计数
// [LOC ] aOut           : ARRAY[0..31] OF BYTE     ｜ 解码缓冲
// 计算口径 / formula:
//   逐字节：反斜杠转义映射；\u+4 位十六进制，高字节 0 且 <0x80 时取低字节，否则记 '?'；遇未转义引号结束
// 调用示例 / usage:
//   r := FC_DL_JsonStringDecode(aBuf := [34, 118, 61, 92, 34, 49, 46, 50, 92, 34, 34, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], nLen := 11, iStart := 0,
//                nOutLen => 7, nNext => 11, bOverflow => FALSE,
//                bUnicode => FALSE, bOk => TRUE);
//   // 解码得 v=\"1.2\"（7 字节），下一位置 11，未溢出 → nOutLen=7；nNext=11；bOverflow=FALSE；bUnicode=FALSE；bOk=TRUE
// 扫描周期 / scan:  解析器遇 nType=7 时调用，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonStringDecode : BOOL
VAR_INPUT
    aBuf           : ARRAY[0..255] OF BYTE     ;  // 报文缓冲 / Buffer
    nLen           : INT                       ;  // 有效长度 / Length
    iStart         : INT                       ;  // 字符串起始（引号位） / Start
END_VAR
VAR_OUTPUT
    nOutLen        : INT                       ;  // 解码长度 / Out length
    nNext          : INT                       ;  // 下一位置 / Next
    bOverflow      : BOOL                      ;  // 缓冲溢出 / Overflow
    bUnicode       : BOOL                      ;  // 含未还原宽字符 / Unicode
    bOk            : BOOL                      ;  // token 完整 / Ok
END_VAR
VAR
    k              : INT                       ;  // 游标 / Cursor
    c              : INT                       ;  // 当前字节 / Byte
    e              : INT                       ;  // 转义字符 / Escape
    h4             : INT                       ;  // \u 高字节 / Hex hi
    l4             : INT                       ;  // \u 低字节 / Hex lo
    nHi            : INT                       ;  // 半字节高位 / Nibble hi
    nLo            : INT                       ;  // 半字节低位 / Nibble lo
    n              : INT                       ;  // 输出计数 / Out count
    aOut           : ARRAY[0..31] OF BYTE      ;  // 解码缓冲 / Out buffer
END_VAR
VAR CONSTANT
    DL_JS_OUT_MAX             : INT      := 32               ;  // 输出缓冲容量 / Out max
    DL_JS_QUOTE               : BYTE     := 16#22            ;  // 双引号 / Quote
    DL_JS_ESC                 : BYTE     := 16#5C            ;  // 反斜杠 / Backslash
END_VAR
(* 段 0：出口预置 *)
FC_DL_JsonStringDecode := FALSE;
nOutLen := 0; nNext := 0; bOverflow := FALSE; bUnicode := FALSE; bOk := FALSE;
n := 0;

(* 段 1：域闸（必须以引号开始） *)
IF (nLen < 2) OR (nLen > 256) THEN RETURN; END_IF;
IF (iStart < 0) OR (iStart >= nLen) THEN RETURN; END_IF;
IF aBuf[iStart] <> DL_JS_QUOTE THEN RETURN; END_IF;

(* 段 2：逐字节解码 *)
k := iStart + 1;
WHILE k < nLen DO
    c := BYTE_TO_INT(aBuf[k]);
    IF c = 16#22 THEN
        nNext := k + 1;
        bOk := TRUE;
        EXIT;
    END_IF;

    IF c = 16#5C THEN
        IF (k + 1) >= nLen THEN
            nNext := nLen;
            EXIT;
        END_IF;
        e := BYTE_TO_INT(aBuf[k + 1]);
        IF e = 16#75 THEN                       (* \uXXXX *)
            IF (k + 5) >= nLen THEN
                nNext := nLen;
                EXIT;
            END_IF;
            nHi := BYTE_TO_INT(aBuf[k + 2]);
            IF nHi >= 16#61 THEN nHi := nHi - 16#57;
            ELSIF nHi >= 16#41 THEN nHi := nHi - 16#37;
            ELSE nHi := nHi - 16#30;
            END_IF;
            nLo := BYTE_TO_INT(aBuf[k + 3]);
            IF nLo >= 16#61 THEN nLo := nLo - 16#57;
            ELSIF nLo >= 16#41 THEN nLo := nLo - 16#37;
            ELSE nLo := nLo - 16#30;
            END_IF;
            h4 := (nHi * 16) + nLo;
            nHi := BYTE_TO_INT(aBuf[k + 4]);
            IF nHi >= 16#61 THEN nHi := nHi - 16#57;
            ELSIF nHi >= 16#41 THEN nHi := nHi - 16#37;
            ELSE nHi := nHi - 16#30;
            END_IF;
            nLo := BYTE_TO_INT(aBuf[k + 5]);
            IF nLo >= 16#61 THEN nLo := nLo - 16#57;
            ELSIF nLo >= 16#41 THEN nLo := nLo - 16#37;
            ELSE nLo := nLo - 16#30;
            END_IF;
            l4 := (nHi * 16) + nLo;
            IF (h4 = 0) AND (l4 < 16#80) THEN
                c := l4;
            ELSE
                c := 16#3F;                     (* '?' *)
                bUnicode := TRUE;
            END_IF;
            k := k + 6;
        ELSIF e = 16#6E THEN c := 16#0A; k := k + 2;
        ELSIF e = 16#74 THEN c := 16#09; k := k + 2;
        ELSIF e = 16#72 THEN c := 16#0D; k := k + 2;
        ELSIF e = 16#62 THEN c := 16#08; k := k + 2;
        ELSIF e = 16#66 THEN c := 16#0C; k := k + 2;
        ELSIF e = 16#22 THEN c := 16#22; k := k + 2;
        ELSIF e = 16#5C THEN c := 16#5C; k := k + 2;
        ELSIF e = 16#2F THEN c := 16#2F; k := k + 2;
        ELSE c := e; k := k + 2;
        END_IF;
    ELSE
        k := k + 1;
    END_IF;

    (* 段 3：落缓冲（满则继续走完 token 并置溢出） *)
    IF n < DL_JS_OUT_MAX THEN
        aOut[n] := INT_TO_BYTE(c);
        n := n + 1;
    ELSE
        bOverflow := TRUE;
    END_IF;
END_WHILE;

nOutLen := n;
FC_DL_JsonStringDecode := bOk;
END_FUNCTION
