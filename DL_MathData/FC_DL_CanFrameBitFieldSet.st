(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanFrameBitFieldSet
 * 类型 (Type)           : FC（CAN 载荷位域写入：读改写，保留其余位）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       : 把无符号值写进载荷的指定位置，其余位保持不变。与
 *                         Get 共用同一套位索引换算（Intel 从 LSB 数、Motorola
 *                         起始位是最高位）。逐位读改写而不是整字节覆盖，所以
 *                         同字节里塞两个信号也不会互相踩。
 *                         现场价值：发送侧组帧错一位，接收侧看到的是"合法但错"的
 *                         工程量，比丢帧难查得多。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Vector DBC 文件格式说明
 *                         （byte order / start bit 定义）独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         字节回写走 DWORD_TO_BYTE，避免各平台 BYTE 位操作差异。
 * 接口约定 (Contract)   : aData 以 VAR_IN_OUT 传入并原地修改；只写 ≤32 位；
 *                         位范围越界一律拒写（bInvalid=TRUE 且载荷不变）。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN_OUT] aData     : ARRAY[0..7] OF BYTE ｜ 待组帧载荷，原地改写
// [IN   ] nStartBit : INT ｜ 起始位（Intel=最低位，Motorola=最高位）
// [IN   ] nLen      : INT ｜ 字段长度 1~32
// [IN   ] dwVal     : DWORD｜ 待写入的无符号值（高于 nLen 的位丢弃）
// [IN   ] bMotorola : BOOL｜ TRUE=Motorola/大端
// [OUT  ] bInvalid  : BOOL ｜ 位范围越界（此时载荷未被改动）
// [OUT  ] bChanged  : BOOL ｜ 实际改变了载荷内容
// 调用示例 / usage: FC_DL_CanFrameBitFieldSet(aData := aTxPayload, nStartBit := 8,
//   nLen := 16, dwVal := dwTarget, bMotorola := FALSE,
//   bInvalid => bBad, bChanged => bChg);
// 扫描周期 / scan:   纯函数（除 IN_OUT 载荷）；每个信号每次组帧调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanFrameBitFieldSet : INT
VAR_IN_OUT
    aData : ARRAY[0..7] OF BYTE;
END_VAR
VAR_INPUT
    nStartBit : INT;
    nLen      : INT;
    dwVal     : DWORD;
    bMotorola : BOOL;
END_VAR
VAR_OUTPUT
    bInvalid : BOOL;
    bChanged : BOOL;
END_VAR
VAR
    dwOne  : DWORD := 16#00000001;
    dwM256 : DWORD := 16#00000100;
    dwByte : DWORD;
    dwBit  : DWORD;
    dwMask : DWORD;
    k      : INT;
    nLsb   : INT;
    nMsb   : INT;
    nBit   : INT;
    nByte  : INT;
    nInBy  : INT;
    bWant  : BOOL;
    bHave  : BOOL;
END_VAR

FC_DL_CanFrameBitFieldSet := 0;
bInvalid := FALSE;
bChanged := FALSE;

IF (nLen < 1) OR (nLen > 32) OR (nStartBit < 0) OR (nStartBit > 63) THEN
    bInvalid := TRUE;
ELSE
    IF bMotorola THEN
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
        FOR k := 0 TO nLen - 1 DO
            nBit := nLsb + k;
            nByte := nBit / 8;
            nInBy := nBit - nByte * 8;

            dwBit := SHL(dwOne, k) AND dwVal;
            bWant := (dwBit <> 16#00000000);

            dwByte := BYTE_TO_DWORD(aData[nByte]);
            dwBit := SHR(dwByte, nInBy) AND dwOne;
            bHave := (dwBit = dwOne);

            IF bWant <> bHave THEN
                IF bWant THEN
                    (* 置位：按字节内偏移移位后或上 *)
                    dwByte := dwByte OR SHL(dwOne, nInBy);
                ELSE
                    (* 清位：用 0xFF 减该位掩码得到"除该位外全 1" *)
                    dwMask := dwM256 - SHL(dwOne, nInBy) - dwOne;
                    dwByte := dwByte AND dwMask;
                END_IF
                dwMask := dwM256 - dwOne;              // 0x00FF
                aData[nByte] := DWORD_TO_BYTE(dwByte AND dwMask);
                bChanged := TRUE;
            END_IF
        END_FOR
    END_IF
END_IF

END_FUNCTION
