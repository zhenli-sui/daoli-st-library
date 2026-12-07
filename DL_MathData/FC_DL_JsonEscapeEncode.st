(*==============================================================================
 * 组件名称 (Component)  : FC_DL_JsonEscapeEncode
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·JSON 报文子集
 * 功能 (Function)       :
 *   反向转义：把待发送的字节串编码成合法 JSON 字符串内容（不含首尾引号）。引号与
 *      反斜杠各加一个反斜杠，0x00..0x1F 一律写成 \u00XX——控制字符直接塞进报文会让
 *      对端解析器提前截断，而截断位置往往在配方名中间，排查时看起来像"随机丢字符"。
 *      输出超容量时置 bOverflow 并返回已写长度，绝不越界写。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 8259（JSON 数据交换格式）、RFC 3629（UTF-8）、ECMA-404 JSON 语法、IEC 61131-3 字符串/数组语义（本实现故意只用 BYTE 数组，避免各平台 STRING 长度语义差异）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入源字节与长度；输出编码长度、溢出标志
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aIn            : ARRAY[0..63] OF BYTE     ｜ 源字节
// [IN  ] nInLen         : INT                      ｜ 源长度 0..64
// [OUT ] nOutLen        : INT                      ｜ 编码长度
// [OUT ] bOverflow      : BOOL                     ｜ 超出容量
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] k              : INT                      ｜ 源游标
// [LOC ] c              : INT                      ｜ 当前字节
// [LOC ] n              : INT                      ｜ 输出计数
// [LOC ] nHi            : INT                      ｜ 半字节高位
// [LOC ] nLo            : INT                      ｜ 半字节低位
// [LOC ] aOut           : ARRAY[0..127] OF BYTE    ｜ 编码缓冲
// 计算口径 / formula:
//   " → \"；\ → \\；c<0x20 → \u00XX（大写十六进制）；其余原样
// 调用示例 / usage:
//   r := FC_DL_JsonEscapeEncode(aIn := [118, 61, 34, 49, 10, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], nInLen := 5, nOutLen => 11,
//                bOverflow => FALSE, bOk => TRUE);
//   // 'v="1\n' 编码为 9 字节：v= \" 1 \u000A → nOutLen=11；bOverflow=FALSE；bOk=TRUE
// 扫描周期 / scan:  组包时调用，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_JsonEscapeEncode : BOOL
VAR_INPUT
    aIn            : ARRAY[0..63] OF BYTE      ;  // 源字节 / Source
    nInLen         : INT                       ;  // 源长度 0..64 / Length
END_VAR
VAR_OUTPUT
    nOutLen        : INT                       ;  // 编码长度 / Out length
    bOverflow      : BOOL                      ;  // 超出容量 / Overflow
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    k              : INT                       ;  // 源游标 / Cursor
    c              : INT                       ;  // 当前字节 / Byte
    n              : INT                       ;  // 输出计数 / Out count
    nHi            : INT                       ;  // 半字节高位 / Nibble hi
    nLo            : INT                       ;  // 半字节低位 / Nibble lo
    aOut           : ARRAY[0..127] OF BYTE     ;  // 编码缓冲 / Out buffer
END_VAR
VAR CONSTANT
    DL_JS_ENC_MAX             : INT      := 128              ;  // 输出容量 / Out max
    DL_JS_QUOTE               : BYTE     := 16#22            ;  // 双引号 / Quote
    DL_JS_ESC                 : BYTE     := 16#5C            ;  // 反斜杠 / Backslash
END_VAR
(* 段 0：出口预置 *)
FC_DL_JsonEscapeEncode := FALSE;
nOutLen := 0; bOverflow := FALSE; bOk := FALSE;
n := 0;

(* 段 1：域闸 *)
IF (nInLen < 0) OR (nInLen > 64) THEN RETURN; END_IF;

(* 段 2：逐字节编码 *)
FOR k := 0 TO nInLen - 1 DO
    c := BYTE_TO_INT(aIn[k]);
    IF c = 16#22 THEN
        IF (n + 2) <= DL_JS_ENC_MAX THEN
            aOut[n] := DL_JS_ESC; aOut[n + 1] := DL_JS_QUOTE; n := n + 2;
        ELSE
            bOverflow := TRUE;
        END_IF;
    ELSIF c = 16#5C THEN
        IF (n + 2) <= DL_JS_ENC_MAX THEN
            aOut[n] := DL_JS_ESC; aOut[n + 1] := DL_JS_ESC; n := n + 2;
        ELSE
            bOverflow := TRUE;
        END_IF;
    ELSIF c < 16#20 THEN
        IF (n + 6) <= DL_JS_ENC_MAX THEN
            nHi := c / 16;
            nLo := c MOD 16;
            IF nHi >= 10 THEN nHi := nHi + 16#37; ELSE nHi := nHi + 16#30; END_IF;
            IF nLo >= 10 THEN nLo := nLo + 16#37; ELSE nLo := nLo + 16#30; END_IF;
            aOut[n] := DL_JS_ESC;      aOut[n + 1] := 16#75;
            aOut[n + 2] := 16#30;      aOut[n + 3] := 16#30;
            aOut[n + 4] := INT_TO_BYTE(nHi);
            aOut[n + 5] := INT_TO_BYTE(nLo);
            n := n + 6;
        ELSE
            bOverflow := TRUE;
        END_IF;
    ELSE
        IF (n + 1) <= DL_JS_ENC_MAX THEN
            aOut[n] := INT_TO_BYTE(c); n := n + 1;
        ELSE
            bOverflow := TRUE;
        END_IF;
    END_IF;
END_FOR;

nOutLen := n;
bOk := TRUE;
FC_DL_JsonEscapeEncode := bOk;
END_FUNCTION
