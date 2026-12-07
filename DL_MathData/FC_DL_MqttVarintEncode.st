(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MqttVarintEncode
 * 类型 (Type)           : FC（MQTT 剩余长度变长整数编码）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 把「剩余长度」整数值编码为 MQTT 固定头使用的变长整数
 *                         （1~4 字节，每字节低 7 位有效，最高位为续接位）。
 *                         现场价值：断线重连后拼装 PUBLISH 报文时，剩余长度算错一个
 *                         字节，整帧就被对端丢弃且不报错——最难查的一类通信故障。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 OASIS MQTT Version 3.1.1
 *                         §2.2.3 Remaining Length 的算法定义与上限 268,435,455
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         纯位运算，无字符串与指针，字节序无关。
 * 接口约定 (Contract)   : 输出 aBuf 仅前 nBytes 字节有效；nVal 超过上限时 bTooBig
 *                         置位且返回 0，调用方不得发送该帧。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] dwVal    : DWORD ｜ 待编码的剩余长度值（0 .. 268435455）
// [OUT  ] aBuf     : ARRAY[0..3] OF BYTE ｜ 编码结果，仅 [0..nBytes-1] 有效
// [OUT  ] nBytes   : INT ｜ 实际占用字节数（1~4）；出错时为 0
// [OUT  ] bTooBig  : BOOL ｜ 超出 MQTT 上限，编码未完成
// 计算口径 / formula: 逐字节取低 7 位，右移 7 位，若仍有值则本字节最高位置 1
// 调用示例 / usage: n := FC_DL_MqttVarintEncode(dwVal := dwBodyLen,
//   aBuf => aLenBuf, nBytes => nLb, bTooBig => bBig);
//   IF (n > 0) AND NOT bBig THEN 把 aLenBuf[0..nLb-1] 接在报文类型字节之后 END_IF
// 扫描周期 / scan:    FUNCTION 无状态；每拼装一帧调用一次，结果可缓存复用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MqttVarintEncode : INT
VAR_INPUT
    dwVal : DWORD;
END_VAR
VAR_OUTPUT
    aBuf    : ARRAY[0..3] OF BYTE;
    nBytes  : INT;
    bTooBig : BOOL;
END_VAR
VAR
    dwV    : DWORD;
    dwM7F  : DWORD;
    dwMax  : DWORD;
    nB     : DINT;
END_VAR

FC_DL_MqttVarintEncode := 0;
nBytes := 0;
bTooBig := FALSE;
aBuf[0] := 0;
aBuf[1] := 0;
aBuf[2] := 0;
aBuf[3] := 0;

dwM7F := 16#0000007F;
dwMax := 16#0FFFFFFF;                          (* 268435455 *)
dwV := dwVal;

IF dwV > dwMax THEN
    bTooBig := TRUE;
    RETURN;
END_IF;

WHILE (dwV > 16#00000000) AND (nBytes < 4) DO
    nB := DWORD_TO_DINT(dwV AND dwM7F);
    dwV := SHR(dwV, 7);
    IF dwV > 16#00000000 THEN
        nB := nB OR 128;                        (* 续接位 *)
    END_IF;
    aBuf[nBytes] := DINT_TO_BYTE(nB);
    nBytes := nBytes + 1;
END_WHILE;

(* 值为 0 时必须编出单字节 0x00，MQTT 不允许零长度编码 *)
IF nBytes = 0 THEN
    aBuf[0] := 0;
    nBytes := 1;
END_IF;

FC_DL_MqttVarintEncode := nBytes;
END_FUNCTION
