(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTcpReadResponseSlice
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·Modbus-TCP
 * 功能 (Function)       :
 *   从读类响应（fc 1~4）的数据区按元素序号取值：位读（fc1/2）按位拆，字读（fc3/4）按大端拆。
 *   ① 位读时数据区是「低位在前」的字节流：第 0 个线圈是首字节 bit0，不是 bit7；
 *      按 bit7 起算会让整组点位整体错位 7 位，且看起来"能读到数"（错值不报错）；
 *   ② 字读时 Modbus 规定每个寄存器高字节在前（大端），与 PLC 内存字节序无关，
 *      不能用 OVERLAP/指针强转，必须显式拼；
 *   ③ 序号越界要返回 bIndexOk=FALSE 且值置 0，不能返回上一拍的残留值——
 *      残留值会被上层当成"本拍有效数据"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 6.1~6.4 节（位/字访问的数据区布局）；
 *                         位序约定见第 6.1 节"first coil is LSB of first byte"
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；仅 BYTE/INT/DINT
 * 接口约定 (Contract)   : aData 为 PDU 第 3 字节起的纯数据区（不含 fc 与字节计数）
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] aData    : ARRAY[1..255] OF BYTE ｜ 数据区，1 号元素为 PDU 第 3 字节
// [IN ] nDataLen : INT  ｜ 数据区实际长度（= 字节计数）
// [IN ] nIndex   : INT  ｜ 元素序号，0 起（位读为第几个线圈，字读为第几个寄存器）
// [IN ] bBitMode : BOOL ｜ TRUE=位读（fc1/2），FALSE=字读（fc3/4）
// [OUT] nWordVal : DINT ｜ 字读结果 0..65535（无符号，不用 INT 以免 >32767 变负）
// [OUT] bBitVal  : BOOL ｜ 位读结果
// [OUT] bIndexOk : BOOL ｜ 序号在数据区范围内
// [OUT] bBad     : BOOL ｜ 入参越界
// [RET] 可用     : BOOL（非 bBad）
// 计算口径 / formula: 位: byte = nIndex/8 + 1, bit = nIndex MOD 8；字: byte = nIndex*2 + 1，高字节在前
// 调用示例 / usage:
//   bOk := FC_DL_ModbusTcpReadResponseSlice(aData := aRxData, nDataLen := 6, nIndex := 2,
//            bBitMode := FALSE, nWordVal => nV, bBitVal => bBit,
//            bIndexOk => bIdx, bBad => bB);
// 扫描周期 / scan:  每收到读响应调用一次（按需取元素，可多次调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusTcpReadResponseSlice : BOOL
VAR_INPUT
    aData    : ARRAY[1..255] OF BYTE;   // 数据区 / Data area
    nDataLen : INT;                     // 数据区长度 / Data length
    nIndex   : INT;                     // 元素序号 / Element index (0-based)
    bBitMode : BOOL;                    // 位读 / Bit mode
END_VAR
VAR_OUTPUT
    nWordVal : DINT;   // 字值 / Word value
    bBitVal  : BOOL;   // 位值 / Bit value
    bIndexOk : BOOL;   // 序号有效 / Index valid
    bBad     : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    nBytePos : INT;    // 数据区字节位置 1 起 / Byte position
    nBitPos  : INT;    // 位位置 0..7 / Bit position
    nTmp     : INT;    // 中间量 / Scratch
    nDiv     : INT;    // 位权 / Bit weight
END_VAR
VAR CONSTANT
    DL_BYTE_CNT : INT := 8;   // 每字节 8 位 / Bits per byte
END_VAR

FC_DL_ModbusTcpReadResponseSlice := FALSE;
nWordVal := 0; bBitVal := FALSE; bIndexOk := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (nDataLen < 1) OR (nDataLen > 255) OR (nIndex < 0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF bBitMode THEN
    // 段 2｜位读：低位在前，byte = idx/8+1，bit = idx MOD 8
    nBytePos := (nIndex / DL_BYTE_CNT) + 1;
    nBitPos := nIndex MOD DL_BYTE_CNT;
    IF nBytePos > nDataLen THEN
        bIndexOk := FALSE;
        nWordVal := 0;
        bBitVal := FALSE;
        FC_DL_ModbusTcpReadResponseSlice := TRUE;
        RETURN;
    END_IF;
    nTmp := BYTE_TO_INT(aData[nBytePos]);
    // 用整数除法取位，避免对 INT 做位运算（SHR 只接受 ANY_BIT）
    CASE nBitPos OF
    0: nDiv := 1;
    1: nDiv := 2;
    2: nDiv := 4;
    3: nDiv := 8;
    4: nDiv := 16;
    5: nDiv := 32;
    6: nDiv := 64;
    7: nDiv := 128;
    ELSE
        nDiv := 1;
    END_CASE;
    nTmp := (nTmp / nDiv) MOD 2;
    bBitVal := (nTmp = 1);
    IF bBitVal THEN
        nWordVal := 1;
    ELSE
        nWordVal := 0;
    END_IF;
    bIndexOk := TRUE;
ELSE
    // 段 3｜字读：每寄存器 2 字节，高字节在前
    nBytePos := nIndex * 2 + 1;
    IF (nBytePos + 1) > nDataLen THEN
        bIndexOk := FALSE;
        nWordVal := 0;
        FC_DL_ModbusTcpReadResponseSlice := TRUE;
        RETURN;
    END_IF;
    nWordVal := BYTE_TO_DINT(aData[nBytePos]) * 256 + BYTE_TO_DINT(aData[nBytePos + 1]);
    bIndexOk := TRUE;
END_IF;

FC_DL_ModbusTcpReadResponseSlice := TRUE;
END_FUNCTION
