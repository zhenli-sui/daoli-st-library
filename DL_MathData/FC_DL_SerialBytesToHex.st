(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialBytesToHex
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 字节数组 → 十六进制文本。用于报文抓包落到 HMI 的收发日志、
 *                         写入追溯文件、以及在诊断界面上人工比对。可设大小写与分隔符；
 *                         默认大写且每字节间留一空格——现场比对时无分隔的十六进制串
 *                         几乎无法肉眼找错位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO/IEC 9899 十六进制记法与
 *                         报文日志可读性惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输出容量不足时置 bOverflow 并按容量截断（不写半个字节的文本）；
 *                         所需字符数 = nLen*2 + (nLen-1)（带分隔）或 nLen*2（不带）。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aIn        : ARRAY[0..255] OF BYTE ｜ 源字节
// [IN   ] nLen       : INT ｜ 字节数
// [IN   ] bUpper     : BOOL ｜ TRUE 用 A-F，FALSE 用 a-f
// [IN   ] bSeparate  : BOOL ｜ TRUE 每字节后加一个空格（末字节后不加）
// [IN_OUT] aOut      : ARRAY[0..511] OF BYTE ｜ 文本输出
// [OUT  ] bOverflow  : BOOL ｜ 容量不足
// [RET  ] 字符数 : INT
// 计算口径 / formula: 高半字节先输出；nibble<10 → 0x30+n，否则 0x37+n（大写）/0x57+n（小写）
// 调用示例 / usage: n := FC_DL_SerialBytesToHex(aIn := aFrame, nLen := 8, bUpper := TRUE,
//   bSeparate := TRUE, aOut := aTxt);  // aTxt[0..n-1] = "01 02 0A ..."
// 扫描周期 / scan:  FUNCTION 无状态；仅在需要显示或记录时调用，勿放在高速循环里
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialBytesToHex : INT
VAR_INPUT
    aIn       : ARRAY[0..255] OF BYTE;
    nLen      : INT;
    bUpper    : BOOL;
    bSeparate : BOOL;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..511] OF BYTE;
END_VAR
VAR_OUTPUT
    bOverflow : BOOL;
END_VAR
VAR
    i     : INT;
    nOut  : INT;
    nByte : DINT;
    nHi   : DINT;
    nLo   : DINT;
    nBase : DINT;
    bStop : BOOL;
END_VAR

FC_DL_SerialBytesToHex := 0;
bOverflow := FALSE;
nOut := 0;
bStop := FALSE;

IF (nLen <= 0) OR (nLen > 256) THEN
    RETURN;
END_IF;

IF bUpper THEN
    nBase := 55;                               (* 'A' - 10 *)
ELSE
    nBase := 87;                               (* 'a' - 10 *)
END_IF;

i := 0;
WHILE (i < nLen) AND (NOT bStop) DO
    nByte := BYTE_TO_DINT(aIn[i]);
    nHi := nByte / 16;
    nLo := nByte MOD 16;

    IF (nOut + 2) > 511 THEN
        bOverflow := TRUE;
        bStop := TRUE;
    ELSE
        IF nHi < 10 THEN
            aOut[nOut] := DINT_TO_BYTE(48 + nHi);
        ELSE
            aOut[nOut] := DINT_TO_BYTE(nBase + nHi);
        END_IF;
        nOut := nOut + 1;

        IF nLo < 10 THEN
            aOut[nOut] := DINT_TO_BYTE(48 + nLo);
        ELSE
            aOut[nOut] := DINT_TO_BYTE(nBase + nLo);
        END_IF;
        nOut := nOut + 1;

        IF bSeparate AND ((i + 1) < nLen) THEN
            IF nOut > 511 THEN
                bOverflow := TRUE;
                bStop := TRUE;
            ELSE
                aOut[nOut] := 32;
                nOut := nOut + 1;
            END_IF;
        END_IF;
    END_IF;

    i := i + 1;
END_WHILE;

IF nOut > 512 THEN
    nOut := 512;
    bOverflow := TRUE;
END_IF;

FC_DL_SerialBytesToHex := nOut;

END_FUNCTION
