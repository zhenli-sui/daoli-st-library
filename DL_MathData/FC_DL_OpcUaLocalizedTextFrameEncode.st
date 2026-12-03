(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaLocalizedTextFrameEncode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式
 * 功能 (Function)       : 编 LocalizedText：一个掩码字节 + 可选 locale 串 + 可选
 *                         text 串，两个串各带自己的 Int32 长度前缀。掩码决定哪几段
 *                         真的出现在帧里——缺省段不占字节，写 0 长度占位会让对端把
 *                         后续字段整体前移。中文现场的另一个坑是 locale 写 "cn"：
 *                         规范要求 RFC 5646 形式（zh-CN），对端按无 locale 处理，
 *                         界面上就退回默认语言，且不报错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 3 §12.2 LocalizedText
 *                         结构与 Part 6 §5.2.2.14 编码掩码独立实现；未复制任何源码。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 掩码 0x01 locale、0x02 text；两段都缺省时只写 1 字节 0x00，
 *                         这是合法的"空本地化文本"；缓冲 64 字节，超限置 bOverflow。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aLocale    : ARRAY[0..15] OF BYTE ｜ locale 字节（如 zh-CN）
// [IN   ] nLocaleLen : INT ｜ locale 字节数
// [IN   ] aText      : ARRAY[0..39] OF BYTE ｜ 正文字节
// [IN   ] nTextLen   : INT ｜ 正文字节数
// [IN   ] bHasLocale : BOOL｜ 写 locale 段
// [IN   ] bHasText   : BOOL｜ 写 text 段
// [IN_OUT] aOut      : ARRAY[0..63] OF BYTE ｜ 输出段
// [OUT  ] nFrameLen  : INT ｜ 写出字节数
// [OUT  ] bMask      : BYTE｜ 实际掩码
// [OUT  ] bOverflow  : BOOL｜ 缓冲不足
// [OUT  ] bBad       : BOOL｜ 长度非法
// [RET  ] 写出字节数 : INT
// 计算口径 / formula: len = 1 + [4+localeLen] + [4+textLen]
// 调用示例 / usage: n := FC_DL_OpcUaLocalizedTextFrameEncode(aLocale := aLoc, nLocaleLen := 5,
//   aText := aTxt, nTextLen := 12, bHasLocale := TRUE, bHasText := TRUE, aOut := aBuf,
//   nFrameLen => nLen, bMask => bMk, bOverflow => bOv, bBad => bBd);
// 扫描周期 / scan:  FUNCTION 无状态；编显示名/描述时调用
// 运行环境 / env:   IEC 61131-3 标准 ST；仅字节搬运
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaLocalizedTextFrameEncode : INT
VAR_INPUT
    aLocale    : ARRAY[0..15] OF BYTE;
    nLocaleLen : INT;
    aText      : ARRAY[0..39] OF BYTE;
    nTextLen   : INT;
    bHasLocale : BOOL;
    bHasText   : BOOL;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..63] OF BYTE;
END_VAR
VAR_OUTPUT
    nFrameLen : INT;
    bMask     : BYTE;
    bOverflow : BOOL;
    bBad      : BOOL;
END_VAR
VAR
    i     : INT;
    nPos  : INT;
    nNeed : INT;
    nL    : INT;
    nT    : INT;
END_VAR

FC_DL_OpcUaLocalizedTextFrameEncode := 0;
nFrameLen := 0;
bMask := 16#00;
bOverflow := FALSE;
bBad := FALSE;

nL := 0;
nT := 0;
IF bHasLocale THEN
    nL := nLocaleLen;
    IF (nL < 0) OR (nL > 16) THEN
        bBad := TRUE;
        RETURN;
    END_IF;
END_IF;
IF bHasText THEN
    nT := nTextLen;
    IF (nT < 0) OR (nT > 40) THEN
        bBad := TRUE;
        RETURN;
    END_IF;
END_IF;

nNeed := 1;
IF bHasLocale THEN
    nNeed := nNeed + 4 + nL;
    bMask := bMask OR 16#01;
END_IF;
IF bHasText THEN
    nNeed := nNeed + 4 + nT;
    bMask := bMask OR 16#02;
END_IF;

IF nNeed > 64 THEN
    bOverflow := TRUE;
    RETURN;
END_IF;

nPos := 0;
aOut[nPos] := bMask;
nPos := nPos + 1;

IF bHasLocale THEN
    aOut[nPos] := INT_TO_BYTE(nL AND 16#FF);
    aOut[nPos + 1] := INT_TO_BYTE(SHR(INT_TO_DWORD(nL), 8) AND 16#FF);
    aOut[nPos + 2] := 16#00;
    aOut[nPos + 3] := 16#00;
    nPos := nPos + 4;
    FOR i := 0 TO nL - 1 DO
        aOut[nPos + i] := aLocale[i];
    END_FOR;
    nPos := nPos + nL;
END_IF;

IF bHasText THEN
    aOut[nPos] := INT_TO_BYTE(nT AND 16#FF);
    aOut[nPos + 1] := INT_TO_BYTE(SHR(INT_TO_DWORD(nT), 8) AND 16#FF);
    aOut[nPos + 2] := 16#00;
    aOut[nPos + 3] := 16#00;
    nPos := nPos + 4;
    FOR i := 0 TO nT - 1 DO
        aOut[nPos + i] := aText[i];
    END_FOR;
    nPos := nPos + nT;
END_IF;

nFrameLen := nPos;
FC_DL_OpcUaLocalizedTextFrameEncode := nFrameLen;
END_FUNCTION
