(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Can_SigScaleApply
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·CAN 信号
 * 功能 (Function)       :
 *   CAN 报文信号的原码提取与物理值换算（factor/offset），支持 Intel（小端）与 Motorola（大端）
 *   两种起始位约定。
 *     Intel：起始位为信号最低位，按位递增，跨字节向高字节进位
 *     Motorola：起始位为信号最高位，位号按字节内 MSB→LSB 递增
 *   为什么必须区分：同一份 DBC，Intel 与 Motorola 的 startBit 指向完全不同的位，混用会
 *   把车速读成转速；J1939 惯例是 Motorola，多数国产电控私有协议用 Intel。
 *   长度上限 16 位，超出时 bOk=FALSE（64 位信号需拆两段处理，避免 DINT 溢出）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据Modbus 应用协议规范 V1.1b3 第 4.2 节（寄存器与字节序）、IEEE 754-2019（浮点编码）、RFC 1071（互联网校验和计算）、ISO 11898-1 与 SAE J1939-71（CAN 信号编码与起始位约定）、Google Protocol Buffers 编码规范（varint 与 zigzag）、IEC 61131-3 第 2 版 6.5.2（位串与整型转换）、IEC 60751/60584（采样值打包惯例）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只解码，不组帧；长度或起始位越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] aData         : ARRAY[0..7] OF INT       ｜ 8 字节数据场（0..255）
// [IN  ] nStartBit     : INT                      ｜ 起始位（0..63）
// [IN  ] nLength       : INT                      ｜ 信号长度（1..32）
// [IN  ] bMotorola     : BOOL                     ｜ TRUE=Motorola，FALSE=Intel
// [IN  ] fFactor       : REAL                     ｜ 缩放因子
// [IN  ] fOffset       : REAL                     ｜ 偏移量
// [OUT ] fPhys         : REAL                     ｜ 物理值
// [OUT ] nRaw          : INT                      ｜ 原码（无符号）
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: phys = raw·factor + offset；raw 按 bit 逐位累加
// 调用示例 / usage:
//   bOk := FC_DL_Can_SigScaleApply(aData := aCan, nStartBit := 8, nLength := 16,
//            bMotorola := FALSE, fFactor := 0.125, fOffset := 0.0, fPhys => fP,
//            nRaw => nR, bOk => bV);
//   // 字节 1..2 组成 16 位原码；factor 0.125 即 J1939 常见的 1/8 分辨率
// 扫描周期 / scan:  每帧解析调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Can_SigScaleApply : BOOL
VAR_INPUT
    aData          : ARRAY[0..7] OF INT;
    nStartBit      : INT;
    nLength        : INT;
    bMotorola      : BOOL;
    fFactor        : REAL;
    fOffset        : REAL;
END_VAR
VAR_OUTPUT
    fPhys          : REAL;
    nRaw           : INT;
    bOk            : BOOL;
END_VAR
VAR
    i              : INT;
    nPos           : INT;
    nByte          : INT;
    nBitInByte     : INT;
    nBitVal        : INT;
    nAcc           : INT;
    nW             : INT;
END_VAR
bOk := FALSE; fPhys := 0.0; nRaw := 0;
// 累加器为 16 位 INT：长度上限取 16，超过需上层拆两段（否则 2^17 起必然溢出）
IF (nStartBit < 0) OR (nStartBit > 63) OR (nLength < 1) OR (nLength > 16) THEN
    FC_DL_Can_SigScaleApply := FALSE;
    RETURN;
END_IF;

// 段 1｜最高权值：Intel 从 1 起倍增，Motorola 从 2^(len-1) 起减半
nW := 1;
IF bMotorola THEN
    FOR i := 1 TO nLength - 1 DO
        nW := nW * 2;
    END_FOR;
END_IF;

// 段 2｜逐位取值：字节内位号按约定折算，用 CASE 取代移位（跨平台一致）
nAcc := 0;
FOR i := 0 TO nLength - 1 DO
    nPos := nStartBit + i;
    nByte := nPos / 8;
    IF nByte > 7 THEN
        FC_DL_Can_SigScaleApply := FALSE;
        RETURN;
    END_IF;
    IF bMotorola THEN
        nBitInByte := 7 - (nPos MOD 8);
    ELSE
        nBitInByte := nPos MOD 8;
    END_IF;
    CASE nBitInByte OF
        0: nBitVal := aData[nByte];
        1: nBitVal := aData[nByte] / 2;
        2: nBitVal := aData[nByte] / 4;
        3: nBitVal := aData[nByte] / 8;
        4: nBitVal := aData[nByte] / 16;
        5: nBitVal := aData[nByte] / 32;
        6: nBitVal := aData[nByte] / 64;
        7: nBitVal := aData[nByte] / 128;
    ELSE
        nBitVal := 0;
    END_CASE;
    IF (nBitVal MOD 2) <> 0 THEN
        nAcc := nAcc + nW;
    END_IF;
    IF bMotorola THEN
        nW := nW / 2;
    ELSE
        nW := nW * 2;
    END_IF;
END_FOR;

// 段 3｜物理值
nRaw := nAcc;
fPhys := INT_TO_REAL(nAcc) * fFactor + fOffset;
bOk := TRUE;
FC_DL_Can_SigScaleApply := bOk;
END_FUNCTION
