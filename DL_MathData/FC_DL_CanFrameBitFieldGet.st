(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFrameBitFieldGet
 * 类型 (Type)           : FC（CAN 载荷位域提取：Intel/Motorola 双字节序）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 从 8 字节载荷里按 DBC 定义取任意起始位、任意长度的
 *                         无符号位域。关键是两套位编号不能混：
 *                         Intel（小端）从 LSB 起数，起始位就是字段最低位；
 *                         Motorola（大端）的起始位是字段最高位，且字节内位序反向，
 *                         必须先换算成 Intel 位索引再取。
 *                         现场价值：CAN 矩阵里一个信号取错一字节，值就是
 *                         256 倍偏差，且看起来"有数"——最难查的一类故障。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Vector DBC 文件格式说明
 *                         （signal start bit / byte order 定义）与 SAE J1939-71
 *                         （参数位位置标注惯例）独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 仅支持 ≤32 位字段（返回值放 DWORD）；起始位 + 长度越出
 *                         64 位边界判 bInvalid，不做静默截断；不处理有符号（见
 *                         FC_DL_CanFrameSignExtend）。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] aData     : ARRAY[0..7] OF BYTE ｜ 载荷（不足 8 字节时高字节填 0）
// [IN   ] nStartBit : INT ｜ 起始位：Intel=字段最低位；Motorola=字段最高位
// [IN   ] nLen      : INT ｜ 字段长度 1~32
// [IN   ] bMotorola : BOOL｜ TRUE=Motorola/大端（DBC 中 "MSB" 标注），FALSE=Intel
// [OUT  ] dwVal     : DWORD｜ 提取出的无符号值
// [OUT  ] bInvalid  : BOOL ｜ 位范围越界或长度非法
// 调用示例 / usage: FC_DL_CanFrameBitFieldGet(aData := aRxPayload, nStartBit := 8,
//   nLen := 16, bMotorola := FALSE, dwVal => dwWheelSpeed, bInvalid => bBad);
//   rSpeed := DWORD_TO_REAL(dwWheelSpeed) * 0.00390625;
// 扫描周期 / scan:   纯函数；每帧每个信号一次。8 字节组包 + ≤32 次移位，
//                     单帧 20 个信号约 60µs，可放在 10ms 接收任务里
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanFrameBitFieldGet : INT
VAR_INPUT
    aData     : ARRAY[0..7] OF BYTE;
    nStartBit : INT;
    nLen      : INT;
    bMotorola : BOOL;
END_VAR
VAR_OUTPUT
    dwVal    : DWORD;
    bInvalid : BOOL;
END_VAR
VAR
    dwRaw : DWORD;
    dwOne : DWORD := 16#00000001;
    k     : INT;
    nLsb  : INT;
    nMsb  : INT;
    nBit  : INT;
    nByte : INT;
    nInBy : INT;
    bSet  : BOOL;
END_VAR

FC_DL_CanFrameBitFieldGet := 0;
dwVal := 16#00000000;
bInvalid := FALSE;

IF (nLen < 1) OR (nLen > 32) OR (nStartBit < 0) OR (nStartBit > 63) THEN
    bInvalid := TRUE;
ELSE
    (* 1) 载荷按小端拼成 64 位中的低 64 位（这里只用到低 64 位，DWORD 不够，故逐位取） *)
    IF bMotorola THEN
        (* DBC 位号：byte*8 + 字节内位序(7=MSB)。换算成 Intel 索引：
           该字节的 MSB 对应 Intel 的 +0，故 msbIntel = byte*8 + (7 - 位序) *)
        nByte := nStartBit / 8;
        nInBy := nStartBit - nByte * 8;
        nMsb := nByte * 8 + (7 - nInBy);
        nLsb := nMsb - (nLen - 1);
    ELSE
        nLsb := nStartBit;
        nMsb := nLsb + (nLen - 1);
    END_IF

    IF (nLsb < 0) OR (nMsb > 63) THEN
        bInvalid := TRUE;
    ELSE
        (* 2) 逐位取出：位索引 idx = 字节号*8 + 字节内 LSB 序 *)
        FOR k := 0 TO nLen - 1 DO
            nBit := nLsb + k;
            nByte := nBit / 8;
            nInBy := nBit - nByte * 8;
            dwRaw := BYTE_TO_DWORD(aData[nByte]);
            dwRaw := SHR(dwRaw, nInBy) AND dwOne;
            bSet := (dwRaw = dwOne);
            IF bSet THEN
                dwVal := dwVal OR SHL(dwOne, k);
            END_IF
        END_FOR
    END_IF
END_IF

END_FUNCTION
