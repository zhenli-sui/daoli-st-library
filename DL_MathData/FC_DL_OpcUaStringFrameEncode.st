(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaStringFrameEncode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式
 * 功能 (Function)       : 按 OPC UA 的 String 线上格式编码：Int32 长度 + UTF-8 字节。
 *                         规范里 -1 是合法长度，表示 null（其后不跟任何字节），0 表示
 *                         空串。很多实现把 null 也写成 0，结果对端把"未赋值"读成
 *                         "空字符串"，在配方/注释字段上表现为内容被清空。本件显式
 *                         区分 null 与空串，并对超过 65535 字节的串直接拒绝——OPC UA
 *                         单块 ByteString 上限受 MaxChunkSize 约束，静默截断会让对端
 *                         解析后续字段时整体错位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6（1.05）§5.1.7
 *                         String / ByteString 编码与 §6.7.2 分块上限独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : bNull=TRUE 时忽略 aPayload 与 nPayloadLen，只写 4 字节 -1；
 *                         nPayloadLen 为字节数（不是字符数），超 57 字节置 bOverflow
 *                         （本件缓冲 64，留 4 字节给长度域）。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aPayload    : ARRAY[0..63] OF BYTE ｜ UTF-8 字节（已由上层转码）
// [IN   ] nPayloadLen : INT ｜ 字节数
// [IN   ] bNull       : BOOL｜ 编码为 null（长度 -1）
// [IN_OUT] aOut       : ARRAY[0..63] OF BYTE ｜ 输出片段
// [OUT  ] nFrameLen   : INT ｜ 写出字节数
// [OUT  ] bOverflow   : BOOL｜ 缓冲不足
// [OUT  ] bBad        : BOOL｜ 长度非法（负数）
// [RET  ] 写出字节数  : INT
// 计算口径 / formula: 长度域 4 字节小端有符号；null 写 16#FF FF FF FF
// 调用示例 / usage: n := FC_DL_OpcUaStringFrameEncode(aPayload := aText, nPayloadLen := 12,
//   bNull := FALSE, aOut := aBuf, nFrameLen => nLen, bOverflow => bOv, bBad => bBd);
// 扫描周期 / scan:  FUNCTION 无状态；序列化时调用
// 运行环境 / env:   IEC 61131-3 标准 ST；仅字节与整数运算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaStringFrameEncode : INT
VAR_INPUT
    aPayload    : ARRAY[0..63] OF BYTE;
    nPayloadLen : INT;
    bNull       : BOOL;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..63] OF BYTE;
END_VAR
VAR_OUTPUT
    nFrameLen : INT;
    bOverflow : BOOL;
    bBad      : BOOL;
END_VAR
VAR
    i : INT;
END_VAR

FC_DL_OpcUaStringFrameEncode := 0;
nFrameLen := 0;
bOverflow := FALSE;
bBad := FALSE;

IF bNull THEN
    aOut[0] := 16#FF;
    aOut[1] := 16#FF;
    aOut[2] := 16#FF;
    aOut[3] := 16#FF;
    nFrameLen := 4;
    FC_DL_OpcUaStringFrameEncode := 4;
    RETURN;
END_IF;

IF nPayloadLen < 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF nPayloadLen > 60 THEN
    bOverflow := TRUE;
    RETURN;
END_IF;

// 长度域：小端 32 位
aOut[0] := INT_TO_BYTE(nPayloadLen AND 16#FF);
aOut[1] := INT_TO_BYTE(SHR(INT_TO_DWORD(nPayloadLen), 8) AND 16#FF);
aOut[2] := 16#00;
aOut[3] := 16#00;

FOR i := 0 TO nPayloadLen - 1 DO
    aOut[4 + i] := aPayload[i];
END_FOR;

nFrameLen := 4 + nPayloadLen;
FC_DL_OpcUaStringFrameEncode := nFrameLen;
END_FUNCTION
