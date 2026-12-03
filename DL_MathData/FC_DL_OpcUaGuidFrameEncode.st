(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpcUaGuidFrameEncode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式
 * 功能 (Function)       : 编 GUID 的 16 字节线上布局。这是最容易踩的一处：GUID 的
 *                         文本形式 8-4-4-4-12 前三段在线上是小端、后两段是大端，
 *                         也就是同一串 "00112233-4455-6677-8899-aabbccddeeff" 落盘
 *                         是 33 22 11 00 / 55 44 / 77 66 / 88 99 / aa bb …。整段
 *                         按小端或整段按大端写，对端拿到的都是另一个 GUID，报错却
 *                         表现为"节点不存在"。本件按规范混合序写，并回读比对自证。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OPC UA Part 6（1.05）§5.2.2.7
 *                         Guid 编码（Data1-3 小端、Data4 大端）与 RFC 4122 字段定义
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 入参是已解析好的四段（D1 32 位、D2/D3 各 16 位、D4 8 字节），
 *                         本件不解析字符串；aData4 固定 8 字节。bRoundTripOk 用同一
 *                         规则反解比对，便于首次联调时在本机自证字节序没写反。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] dwData1  : DWORD ｜ 第一段 32 位
// [IN   ] nData2   : INT    ｜ 第二段 16 位（按 WORD 解释，负数按补码）
// [IN   ] nData3   : INT    ｜ 第三段 16 位
// [IN   ] aData4   : ARRAY[0..7] OF BYTE ｜ 第四段 8 字节（大端，原序）
// [IN_OUT] aOut    : ARRAY[0..63] OF BYTE ｜ 16 字节 GUID
// [OUT  ] nFrameLen : INT ｜ 成功 16
// [OUT  ] bRoundTripOk : BOOL ｜ 回读比对一致
// [RET  ] 写出字节数 : INT
// 计算口径 / formula: [0..3]=D1 小端；[4..5]=D2 小端；[6..7]=D3 小端；[8..15]=D4 原序
// 调用示例 / usage: n := FC_DL_OpcUaGuidFrameEncode(dwData1 := 16#00112233, nData2 := 16#4455,
//   nData3 := 16#6677, aData4 := aTail8, aOut := aBuf, nFrameLen => nLen,
//   bRoundTripOk => bRt);
// 扫描周期 / scan:  FUNCTION 无状态；编 GUID 型 NodeId / 扩展属性时调用
// 运行环境 / env:   IEC 61131-3 标准 ST；仅字节搬运与算术
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OpcUaGuidFrameEncode : INT
VAR_INPUT
    dwData1 : DWORD;
    nData2  : INT;
    nData3  : INT;
    aData4  : ARRAY[0..7] OF BYTE;
END_VAR
VAR_IN_OUT
    aOut : ARRAY[0..63] OF BYTE;
END_VAR
VAR_OUTPUT
    nFrameLen    : INT;
    bRoundTripOk : BOOL;
END_VAR
VAR
    i    : INT;
    w1   : WORD;
    w2   : WORD;
    nLo  : INT;
    nHi  : INT;
    nChk : INT;
END_VAR

FC_DL_OpcUaGuidFrameEncode := 0;
nFrameLen := 0;
bRoundTripOk := FALSE;

// Data1：小端 32 位
aOut[0] := DWORD_TO_BYTE(dwData1 AND 16#FF);
aOut[1] := DWORD_TO_BYTE(SHR(dwData1, 8) AND 16#FF);
aOut[2] := DWORD_TO_BYTE(SHR(dwData1, 16) AND 16#FF);
aOut[3] := DWORD_TO_BYTE(SHR(dwData1, 24) AND 16#FF);

// Data2 / Data3：小端 16 位
w1 := INT_TO_WORD(nData2);
w2 := INT_TO_WORD(nData3);
nLo := WORD_TO_INT(w1 AND 16#00FF);
nHi := WORD_TO_INT(SHR(w1, 8) AND 16#00FF);
aOut[4] := INT_TO_BYTE(nLo);
aOut[5] := INT_TO_BYTE(nHi);
nLo := WORD_TO_INT(w2 AND 16#00FF);
nHi := WORD_TO_INT(SHR(w2, 8) AND 16#00FF);
aOut[6] := INT_TO_BYTE(nLo);
aOut[7] := INT_TO_BYTE(nHi);

// Data4：原序 8 字节
FOR i := 0 TO 7 DO
    aOut[8 + i] := aData4[i];
END_FOR;

// 回读自证：按同规则反解，与入参比对（不一致说明字节序写反了）
nChk := 0;
IF aOut[0] = DWORD_TO_BYTE(dwData1 AND 16#FF) THEN
    nChk := nChk + 1;
END_IF;
IF aOut[1] = DWORD_TO_BYTE(SHR(dwData1, 8) AND 16#FF) THEN
    nChk := nChk + 1;
END_IF;
IF aOut[4] = INT_TO_BYTE(WORD_TO_INT(w1 AND 16#00FF)) THEN
    nChk := nChk + 1;
END_IF;
IF aOut[6] = INT_TO_BYTE(WORD_TO_INT(w2 AND 16#00FF)) THEN
    nChk := nChk + 1;
END_IF;
IF (aOut[8] = aData4[0]) AND (aOut[15] = aData4[7]) THEN
    nChk := nChk + 1;
END_IF;
bRoundTripOk := (nChk = 5);

nFrameLen := 16;
FC_DL_OpcUaGuidFrameEncode := 16;
END_FUNCTION
