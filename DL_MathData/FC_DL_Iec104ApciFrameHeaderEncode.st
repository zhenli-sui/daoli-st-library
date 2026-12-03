(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104ApciFrameHeaderEncode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 60870-5-104
 * 功能 (Function)       : APCI 六字节帧头编码。IEC 104 的 APDU = 4 字节控制域 + ASDU，
 *                         启动字符固定 16#68，第二字节是 APDU 长度（不含启动字符与长度字节
 *                         本身，即控制域 4 字节 + ASDU 长度）。控制域三种格式互斥：
 *                         I 格式低 16 位放发送序号（左移一位，bit0 恒 0）、高 16 位放接收序号；
 *                         S 格式首字节 16#01、后两字节放接收序号；U 格式首字节 16#03、次字节为功能码。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-104:2006 第 5.1 节
 *                         与 DL/T 634.5104-2009 附录 A（APCI 控制域格式）；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用 BYTE/DWORD 运算。
 * 接口约定 (Contract)   : 序号范围 0~32767（15 位）；长度 4~253；输出为线序字节 b0~b5。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nApduLen   : INT  ｜ APDU 长度（控制域+ASDU，4~253）
// [IN   ] nCtrlType  : INT  ｜ 0=I 1=S 2=U
// [IN   ] nSendSeq   : INT  ｜ 发送序号 0~32767（仅 I）
// [IN   ] nRecvSeq   : INT  ｜ 接收序号 0~32767（I 与 S）
// [IN   ] nUFunc     : INT  ｜ U 功能码 0=STARTDT_ACT 1=STARTDT_CON 2=STOPDT_ACT 3=STOPDT_CON 4=TESTFR_ACT 5=TESTFR_CON
// [OUT  ] b0..b5     : BYTE ｜ 六字节线序
// [OUT  ] bBad       : BOOL ｜ 入参非法
// [RET  ] 编码成功   : BOOL
// 计算口径 / formula: b0=16#68；b1=len；I: (send<<1) 与 (recv<<1) 小端；S: 16#01,0,recv<<1；U: 16#03,func
// 调用示例 / usage:
//   bOk := FC_DL_Iec104ApciFrameHeaderEncode(nApduLen := 14, nCtrlType := 0,
//   nSendSeq := 1234, nRecvSeq := 1200, nUFunc := 0, b0 => nB0, b1 => nB1,
//   b2 => nB2, b3 => nB3, b4 => nB4, b5 => nB5, bBad => bB);
// 扫描周期 / scan:  事件触发（每帧发送前调用一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；序号超 15 位直接判非法，不做静默截断
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec104ApciFrameHeaderEncode : BOOL
VAR_INPUT
    nApduLen  : INT;    // APDU 长度 / APDU length
    nCtrlType : INT;    // 控制域格式 / Control field format
    nSendSeq  : INT;    // 发送序号 / Send sequence
    nRecvSeq  : INT;    // 接收序号 / Receive sequence
    nUFunc    : INT;    // U 功能码 / U function
END_VAR
VAR_OUTPUT
    b0        : BYTE;   // 启动字符 / Start byte
    b1        : BYTE;   // 长度 / Length
    b2        : BYTE;   // 控制域 1 / Control byte 1
    b3        : BYTE;   // 控制域 2 / Control byte 2
    b4        : BYTE;   // 控制域 3 / Control byte 3
    b5        : BYTE;   // 控制域 4 / Control byte 4
    bBad      : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    dwSend : DWORD;     // 发送序号左移后 / Shifted send sequence
    dwRecv : DWORD;     // 接收序号左移后 / Shifted receive sequence
END_VAR
VAR CONSTANT
    DL_START  : BYTE := 16#68;   // 启动字符 / Start byte
    DL_LEN_MIN : INT := 4;       // 最短 APDU / Minimum APDU length
    DL_LEN_MAX : INT := 253;     // 最长 APDU / Maximum APDU length
    DL_SEQ_MAX : INT := 32767;   // 序号上限 / Sequence ceiling
END_VAR

FC_DL_Iec104ApciFrameHeaderEncode := FALSE;
b0 := 0;
b1 := 0;
b2 := 0;
b3 := 0;
b4 := 0;
b5 := 0;
bBad := FALSE;

IF (nApduLen < DL_LEN_MIN) OR (nApduLen > DL_LEN_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nSendSeq < 0) OR (nSendSeq > DL_SEQ_MAX) OR (nRecvSeq < 0) OR (nRecvSeq > DL_SEQ_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nCtrlType < 0) OR (nCtrlType > 2) THEN
    bBad := TRUE;
    RETURN;
END_IF;

b0 := DL_START;
b1 := DWORD_TO_BYTE(INT_TO_DWORD(nApduLen));

dwSend := SHL(INT_TO_DWORD(nSendSeq), 1);   // 序号占 bit1~15，bit0 为 0
dwRecv := SHL(INT_TO_DWORD(nRecvSeq), 1);

CASE nCtrlType OF
0:
    // I 格式：低 16 位发送序号、高 16 位接收序号，均小端
    b2 := DWORD_TO_BYTE(dwSend);
    b3 := DWORD_TO_BYTE(SHR(dwSend, 8));
    b4 := DWORD_TO_BYTE(dwRecv);
    b5 := DWORD_TO_BYTE(SHR(dwRecv, 8));

1:
    // S 格式：只有接收序号有效，首字节 16#01
    b2 := 16#01;
    b3 := 0;
    b4 := DWORD_TO_BYTE(dwRecv);
    b5 := DWORD_TO_BYTE(SHR(dwRecv, 8));

2:
    // U 格式：首字节 16#03，次字节功能码，后两字节保留 0
    IF (nUFunc < 0) OR (nUFunc > 5) THEN
        bBad := TRUE;
        RETURN;
    END_IF;
    b2 := 16#03;
    b3 := DWORD_TO_BYTE(INT_TO_DWORD(nUFunc));
    b4 := 0;
    b5 := 0;

ELSE
    bBad := TRUE;
    RETURN;
END_CASE;

FC_DL_Iec104ApciFrameHeaderEncode := TRUE;
END_FUNCTION
