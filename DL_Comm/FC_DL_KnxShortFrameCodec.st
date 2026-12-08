(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KnxShortFrameCodec
 * 类型 (Type)           : FC（通信：KNX 短帧（1 位/1 字节）编解码）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信协议·楼宇总线
 * 功能 (Function)       : KNX 控制类报文绝大多数是短帧：1 位（开关）或 1 字节
 *                         （百分比、场景号）。短帧不带长度字段，全靠控制字段
 *                         bit7 区分长度。本函数双向工作：bEncode=TRUE 时组帧，
 *                         FALSE 时拆帧，并校验帧校验位（偶校验）——KNX 无 CRC，
 *                         只有这一位奇偶校验，错了只能整帧丢弃。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 KNX 标准帧（KNX Standard
 *                         3/3/4 短帧结构）独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 长帧（bit7=1）不受理，返回 FALSE，交由长帧处理件。
 * 轮次 (Round)          : AUTHOR-R158 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// 参数说明 / Parameter reference
// [IN ] bEncode  : BOOL ｜ TRUE 组帧 / FALSE 拆帧
// [IN ] nCtrl    : INT  ｜ 控制字段（含 TPCI/APCI 高位）
// [IN ] nAddrH   : INT  ｜ 目标地址高字节
// [IN ] nAddrL   : INT  ｜ 目标地址低字节
// [IN ] nData    : INT  ｜ 数据（0..255）
// [IN ] arIn     : ARRAY[0..5] OF BYTE ｜ 拆帧输入
// [OUT] arOut    : ARRAY[0..5] OF BYTE ｜ 组帧输出
// [OUT] bParityOk: BOOL ｜ 偶校验通过
// [OUT] nDataOut : INT  ｜ 拆出的数据
// 调用示例 / usage: bOk := FC_DL_KnxShortFrameCodec(TRUE, 16#80, 16#0A, 16#01, 1, arIn, arOut, bP, nD);
// 扫描周期 / scan:   发送/接收时调用
// 运行环境 / env:   IEC 61131-3 标准 ST；位运算跨平台通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_KnxShortFrameCodec : BOOL
VAR_INPUT
    bEncode : BOOL;
    nCtrl   : INT;
    nAddrH  : INT;
    nAddrL  : INT;
    nData   : INT;
    arIn    : ARRAY[0..5] OF BYTE;
END_VAR
VAR_OUTPUT
    arOut     : ARRAY[0..5] OF BYTE;
    bParityOk : BOOL;
    nDataOut  : INT;
END_VAR
VAR
    i     : INT;
    nOnes : INT;
    nByte : INT;
    nPar  : INT;
    nPow  : INT;
END_VAR

bParityOk := FALSE;
nDataOut := 0;

IF bEncode THEN
    IF ((nCtrl AND 16#80) <> 0) THEN
        FC_DL_KnxShortFrameCodec := FALSE;   // 长帧不走本件
        RETURN;
    END_IF
    arOut[0] := INT_TO_BYTE(nCtrl AND 16#FF);
    arOut[1] := INT_TO_BYTE(nAddrH AND 16#FF);
    arOut[2] := INT_TO_BYTE(nAddrL AND 16#FF);
    arOut[3] := INT_TO_BYTE(nData AND 16#FF);
    // 帧校验：前 4 字节按位异或后取奇偶
    nByte := BYTE_TO_INT(arOut[0]) XOR BYTE_TO_INT(arOut[1]);
    nByte := nByte XOR BYTE_TO_INT(arOut[2]);
    nByte := nByte XOR BYTE_TO_INT(arOut[3]);
    nOnes := 0;
    nPow := 1;
    FOR i := 0 TO 7 DO
        IF ((nByte / nPow) MOD 2) = 1 THEN
            nOnes := nOnes + 1;
        END_IF
        nPow := nPow * 2;
    END_FOR
    nPar := nOnes MOD 2;                     // 偶校验位
    arOut[4] := INT_TO_BYTE(nPar);
    bParityOk := TRUE;
    FC_DL_KnxShortFrameCodec := TRUE;
    RETURN;
END_IF

// 拆帧
IF ((BYTE_TO_INT(arIn[0]) AND 16#80) <> 0) THEN
    FC_DL_KnxShortFrameCodec := FALSE;
    RETURN;
END_IF

nByte := BYTE_TO_INT(arIn[0]) XOR BYTE_TO_INT(arIn[1]);
nByte := nByte XOR BYTE_TO_INT(arIn[2]);
nByte := nByte XOR BYTE_TO_INT(arIn[3]);
nOnes := 0;
nPow := 1;
FOR i := 0 TO 7 DO
    IF ((nByte / nPow) MOD 2) = 1 THEN
        nOnes := nOnes + 1;
    END_IF
    nPow := nPow * 2;
END_FOR

bParityOk := (nOnes MOD 2) = BYTE_TO_INT(arIn[4]);
IF bParityOk THEN
    nDataOut := BYTE_TO_INT(arIn[3]);
    FC_DL_KnxShortFrameCodec := TRUE;
ELSE
    FC_DL_KnxShortFrameCodec := FALSE;
END_IF

END_FUNCTION
