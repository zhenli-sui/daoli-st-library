(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialHexToBytes
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 十六进制文本 → 字节数组。用于把 HMI 上手工录入的报文、
 *                         INI 里的初始化串、扫码枪回传的十六进制码转成二进制缓冲。
 *                         宽容处理常见写法："A1B2"、"A1 B2"、"0xA1,0xB2"、"A1:B2"；
 *                         奇数字符（半字节）判 bBad 而不是左侧补 0——补 0 会把
 *                         "0F1" 解成 00 F1，方向完全错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO/IEC 9899 十六进制常量记法
 *                         与工程界面录入惯例独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 分隔符允许 空格/制表/逗号/冒号/分号/短横线；"0x"/"0X" 前缀成对跳过；
 *                         遇到非法字符置 bBad 并停止，返回已解出的字节数（不丢弃已解部分）。
 * 轮次 (Round)          : AUTHOR-R124 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aText   : ARRAY[0..511] OF BYTE ｜ 十六进制文本
// [IN   ] nTextLen: INT ｜ 文本长度
// [IN_OUT] aOut   : ARRAY[0..255] OF BYTE ｜ 解出的字节
// [OUT  ] bBad    : BOOL ｜ 非法字符或半字节结尾
// [OUT  ] bOverflow : BOOL ｜ 输出容量不足（>256 字节）
// [OUT  ] nBadPos : INT ｜ 首个非法字符位置（-1 表示无）
// [RET  ] 字节数 : INT
// 计算口径 / formula: 每两个十六进制位拼一字节，高位先；大小写均可
// 调用示例 / usage: n := FC_DL_SerialHexToBytes(aText := aHex, nTextLen := nHexLen,
//   aOut := aBin, bBad => bB);  IF NOT bB THEN 送协议解析 END_IF
// 扫描周期 / scan:  FUNCTION 无状态；配置变更或人工录入后调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialHexToBytes : INT
VAR_INPUT
    aText    : ARRAY[0..511] OF BYTE;
    nTextLen : INT;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..255] OF BYTE;
END_VAR
VAR_OUTPUT
    bBad     : BOOL;
    bOverflow: BOOL;
    nBadPos  : INT;
END_VAR
VAR
    i     : INT;
    nCh   : DINT;
    nNib  : DINT;
    nOut  : INT;
    nVal  : DINT;
    nCnt  : INT;
    bStop : BOOL;
END_VAR

FC_DL_SerialHexToBytes := 0;
bBad := FALSE;
bOverflow := FALSE;
nBadPos := -1;
nOut := 0;
nVal := 0;
nCnt := 0;
bStop := FALSE;

IF (nTextLen <= 0) OR (nTextLen > 512) THEN
    bBad := TRUE;
    nBadPos := 0;
    RETURN;
END_IF;

i := 0;
WHILE (i < nTextLen) AND (NOT bStop) DO
    nCh := BYTE_TO_DINT(aText[i]);
    nNib := -1;

    IF (nCh = 48) AND ((i + 1) < nTextLen)
       AND ((BYTE_TO_DINT(aText[i + 1]) = 120) OR (BYTE_TO_DINT(aText[i + 1]) = 88)) THEN
        i := i + 1;                            (* 跳过 0x / 0X 前缀；尾部再 +1，共 2 字符 *)
    ELSE
        IF (nCh >= 48) AND (nCh <= 57) THEN
            nNib := nCh - 48;
        ELSIF (nCh >= 65) AND (nCh <= 70) THEN
            nNib := nCh - 55;
        ELSIF (nCh >= 97) AND (nCh <= 102) THEN
            nNib := nCh - 87;
        ELSE
            (* 分隔符：不打断半字节累积 *)
            IF (nCh = 32) OR (nCh = 9) OR (nCh = 44) OR (nCh = 58)
               OR (nCh = 59) OR (nCh = 45) THEN
                nNib := -1;
            ELSE
                bBad := TRUE;
                nBadPos := i;
                bStop := TRUE;
            END_IF;
        END_IF;

        IF (nNib >= 0) AND (NOT bStop) THEN
            IF nCnt = 0 THEN
                nVal := nNib;
                nCnt := 1;
            ELSE
                IF nOut > 255 THEN
                    bOverflow := TRUE;
                    bStop := TRUE;
                ELSE
                    aOut[nOut] := DINT_TO_BYTE(nVal * 16 + nNib);
                    nOut := nOut + 1;
                    nCnt := 0;
                    nVal := 0;
                END_IF;
            END_IF;
        END_IF;
    END_IF;

    i := i + 1;
END_WHILE;

IF nCnt = 1 THEN
    bBad := TRUE;                              (* 半字节结尾：拒绝左侧补 0 *)
    IF nBadPos < 0 THEN
        nBadPos := i - 1;
    END_IF;
END_IF;

FC_DL_SerialHexToBytes := nOut;

END_FUNCTION
