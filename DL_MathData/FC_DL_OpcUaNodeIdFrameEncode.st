(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaNodeIdFrameEncode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式
 * 功能 (Function)       : 把 NodeId 编成 OPC UA 二进制片段。OPC UA 的 NodeId 有六种
 *                         线上编码，靠一个"编码掩码"字节区分：0x00 两字节（命名空间
 *                         隐含为 0）、0x01 四字节、0x02 数值、0x03 字符串、0x04 GUID、
 *                         0x05 不透明字节串。工程上最常见的错误是把数值型 NodeId 一律
 *                         按 0x02 编（多出 6 字节），或忘了两字节型的命名空间必须是 0，
 *                         于是 0x00 编出来的对象在对端解析成 ns=0 而现场配的是 ns=3。
 *                         本件按优先级自动选最小编码，并在命名空间非 0 时拒绝 0x00。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6（1.05）
 *                         §5.2.2.9 NodeId 编码表与 §5.1.6 编码掩码位定义独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : aOut 容量 64 字节，不足置 bOverflow 且不写出半个 NodeId；
 *                         nIdType 4/5（GUID / 不透明串）本件不处理，置 bUnsupported，
 *                         由 FC_DL_OpcUaGuidFrameEncode 单独负责 GUID 段。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nIdType     : INT  ｜ 标识符类型 0 数值最小 1 数值 2 数值 3 字符串
// [IN   ] nNamespace  : INT ｜ 命名空间索引（0..255，>255 置 bBad）
// [IN   ] dwNumericId : DWORD｜ 数值型标识符
// [IN   ] aStringId   : ARRAY[0..63] OF BYTE ｜ 字符串型标识符的原始字节
// [IN   ] nStringLen : INT  ｜ 字符串字节数
// [IN_OUT] aOut       : ARRAY[0..63] OF BYTE ｜ 输出片段（小端，掩码在 [0]）
// [OUT  ] nFrameLen  : INT  ｜ 写出字节数（失败为 0）
// [OUT  ] nEncMask   : BYTE ｜ 实际采用的编码掩码
// [OUT  ] bOverflow  : BOOL ｜ 缓冲不足
// [OUT  ] bBad       : BOOL ｜ 参数非法
// [OUT  ] bUnsupported : BOOL｜ 类型 4/5 不在本件职责内
// [RET  ] 写出字节数 : INT
// 计算口径 / formula: 两字节 0x00 仅当 nNamespace=0 且 dwNumericId≤255；
//                     四字节 0x01 当 nNamespace≤255 且 dwNumericId≤65535；否则 0x02
// 调用示例 / usage: n := FC_DL_OpcUaNodeIdFrameEncode(nIdType := 2, nNamespace := 3,
//   dwNumericId := 16#0A1B, aStringId := aId, nStringLen := 0, aOut := aBuf,
//   nFrameLen => nLen, nEncMask => bMask, bOverflow => bOv, bBad => bBd,
//   bUnsupported => bUn);
//   IF n > 0 THEN 把 aBuf[0..n-1] 接到请求体尾部 END_IF
// 扫描周期 / scan:  FUNCTION 无状态；组帧时调用，不随周期累积
// 运行环境 / env:   IEC 61131-3 标准 ST；仅整数与字节运算，跨平台一致
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaNodeIdFrameEncode : INT
VAR_INPUT
    nIdType     : INT;
    nNamespace  : INT;
    dwNumericId : DWORD;
    aStringId   : ARRAY[0..63] OF BYTE;
    nStringLen  : INT;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..63] OF BYTE;
END_VAR
VAR_OUTPUT
    nFrameLen    : INT;
    nEncMask     : BYTE;
    bOverflow    : BOOL;
    bBad         : BOOL;
    bUnsupported : BOOL;
END_VAR
VAR
    i      : INT;
    nNeed  : INT;
    nLen   : INT;
END_VAR

FC_DL_OpcUaNodeIdFrameEncode := 0;
nFrameLen := 0;
nEncMask := 16#FF;
bOverflow := FALSE;
bBad := FALSE;
bUnsupported := FALSE;

IF (nNamespace < 0) OR (nNamespace > 255) OR (nIdType < 0) OR (nIdType > 3) THEN
    IF (nIdType > 3) AND (nIdType <= 5) THEN
        bUnsupported := TRUE;
    ELSE
        bBad := TRUE;
    END_IF;
    RETURN;
END_IF;

// 先算长度再写，避免"写了一半发现越界"
IF nIdType = 3 THEN
    nLen := nStringLen;
    IF (nLen < 0) OR (nLen > 57) THEN
        bBad := TRUE;
        RETURN;
    END_IF;
    nNeed := 7 + nLen;   // 掩码1+命名空间2+长度4 = 7
ELSE
    IF nNamespace = 0 AND dwNumericId <= 16#FF THEN
        nIdType := 0;
        nNeed := 2;
    ELSIF nNamespace <= 255 AND dwNumericId <= 16#FFFF THEN
        nIdType := 1;
        nNeed := 4;
    ELSE
        nIdType := 2;
        nNeed := 7;
    END_IF;
END_IF;

IF nNeed > 64 THEN
    bOverflow := TRUE;
    RETURN;
END_IF;

CASE nIdType OF
0:
    aOut[0] := 16#00;
    aOut[1] := DWORD_TO_BYTE(dwNumericId AND 16#FF);
    nEncMask := 16#00;
    nFrameLen := 2;
1:
    aOut[0] := 16#01;
    aOut[1] := INT_TO_BYTE(nNamespace);
    aOut[2] := DWORD_TO_BYTE(dwNumericId AND 16#FF);
    aOut[3] := DWORD_TO_BYTE(SHR(dwNumericId, 8) AND 16#FF);
    nEncMask := 16#01;
    nFrameLen := 4;
2:
    aOut[0] := 16#02;
    aOut[1] := INT_TO_BYTE(nNamespace);
    aOut[2] := 16#00;
    aOut[3] := DWORD_TO_BYTE(dwNumericId AND 16#FF);
    aOut[4] := DWORD_TO_BYTE(SHR(dwNumericId, 8) AND 16#FF);
    aOut[5] := DWORD_TO_BYTE(SHR(dwNumericId, 16) AND 16#FF);
    aOut[6] := DWORD_TO_BYTE(SHR(dwNumericId, 24) AND 16#FF);
    nEncMask := 16#02;
    nFrameLen := 7;
3:
    // 0x03 = 掩码 + 命名空间(UInt16) + 长度(Int32) + 字节
    aOut[0] := 16#03;
    aOut[1] := INT_TO_BYTE(nNamespace);
    aOut[2] := 16#00;
    aOut[3] := INT_TO_BYTE(nStringLen AND 16#FF);
    aOut[4] := INT_TO_BYTE(SHR(INT_TO_DWORD(nStringLen), 8) AND 16#FF);
    aOut[5] := 16#00;
    aOut[6] := 16#00;
    FOR i := 0 TO nStringLen - 1 DO
        aOut[7 + i] := aStringId[i];
    END_FOR;
    nEncMask := 16#03;
    nFrameLen := 7 + nStringLen;
ELSE
    bBad := TRUE;
    RETURN;
END_CASE;

FC_DL_OpcUaNodeIdFrameEncode := nFrameLen;
END_FUNCTION
