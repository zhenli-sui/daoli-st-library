(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialVarintEncode
 * 类型 (Type)           : FC（通信：LEB128 变长无符号整数编码）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 与 SerialVarintDecode 配对。把 32 位值压成 1~5 字节：
 *                         每字节低 7 位装数据、高位 1 表示"还有后续"。常用于事件
 *                         序号、累计计数、位置增量这类"多数很小、偶尔很大"的字段，
 *                         按固定 4 字节发会浪费一半带宽。编码规则朴素但有两个易错点
 *                         本件已固化：① 值为 0 也必须输出 1 个字节（不能发 0 长度）；
 *                         ② 末字节的高位必须清掉，否则对端会继续往后读（即"越界读"）。
 *                         现场价值：紧凑上行报文可自洽收发，不必两端各写一套。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 LEB128（DWARF 第 7.6 节）
 *                         编码规则独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输出缓冲 aOut 至少 5 字节；nLen 返回实际写入字节数
 *                         （1~5）。入参按 32 位无符号解释，故负数会编成 5 字节
 *                         （这是有符号负数的补码表示，属预期行为，调用方需知晓）。
 * 轮次 (Round)          : AUTHOR-R128 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] diValue : DINT  ｜ 待编码值（按 32 位无符号装）
// [IN   ] nCap    : INT   ｜ 输出缓冲容量（≥5 才可能编码成功）
// [OUT  ] aOut    : ARRAY[0..4] OF BYTE ｜ 编码结果
// [OUT  ] nLen    : INT   ｜ 实际字节数 1~5
// [OUT  ] bOk     : BOOL  ｜ 编码成功
// [OUT  ] nReason : INT   ｜ 0 成功 1 容量不足
// 调用示例 / usage: nRc := FC_DL_SerialVarintEncode(diValue := diEventSeq,
//     nCap := 5, aOut => aEnc, nLen => nEnc, bOk => bOk, nReason => nWhy);
//   IF bOk THEN 从 aEnc[0] 起发 nEnc 字节 END_IF
// 扫描周期 / scan:   纯函数；组帧时调用，最多 5 次循环
// 运行环境 / env:   IEC 61131-3 标准 ST；DWORD 移位与 BYTE 转换即可，
//                    CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_SerialVarintEncode : INT
VAR_INPUT
    diValue : DINT;
    nCap    : INT;
END_VAR
VAR_OUTPUT
    aOut    : ARRAY[0..4] OF BYTE;
    nLen    : INT;
    bOk     : BOOL;
    nReason : INT;
END_VAR
VAR
    dw     : DWORD;
    nByte  : INT;
    bMore  : BOOL;
    i      : INT;
    dwPart : DWORD;
END_VAR

FC_DL_SerialVarintEncode := 0;
nLen := 0;
bOk := FALSE;
nReason := 0;
FOR i := 0 TO 4 DO
    aOut[i] := BYTE#0;
END_FOR

IF nCap < 5 THEN
    nReason := 1;
    FC_DL_SerialVarintEncode := 1;
    RETURN;
END_IF

dw := DINT_TO_DWORD(diValue);
bMore := TRUE;
i := 0;

WHILE bMore AND (i < 5) DO
    (* 1) 取低 7 位 *)
    dwPart := dw AND 16#0000007F;
    dw := SHR(dw, 7);
    (* 2) 末字节清高位，其余置高位表示续 *)
    IF dw <> 0 THEN
        bMore := TRUE;
        nByte := DWORD_TO_INT(dwPart) + 128;
    ELSE
        bMore := FALSE;
        nByte := DWORD_TO_INT(dwPart);
    END_IF
    aOut[i] := INT_TO_BYTE(nByte);
    i := i + 1;
END_WHILE

nLen := i;
(* 3) 五字节用尽仍有剩余（理论不可达：32 位最多 5×7=35 位），防御性置失败 *)
IF dw <> 0 THEN
    bOk := FALSE;
    nReason := 1;
ELSE
    bOk := TRUE;
END_IF

END_FUNCTION
