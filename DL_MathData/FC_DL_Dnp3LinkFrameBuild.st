(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3LinkFrameBuild
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·DNP3 帧层
 * 功能 (Function)       :
 *   DNP3 链路层组帧：起始字节 0x05 0x64 + LEN + CTRL + 目的地址(2,小端) +
 *   源地址(2,小端) + 头部 CRC，其后用户数据按 16 字节分块，每块尾随 2 字节 CRC
 *   （末块可短，CRC 只覆盖该块实际字节）。
 *   三个易错点全部显式处理：① LEN 计的是"CTRL 起到用户数据末"的字节数（=5+数据长），
 *   不含任何 CRC，多算 2 会让从站把 CRC 当数据；② 头 CRC 覆盖含起始字节在内的 8 字节，
 *   不是 6 字节；③ 数据 CRC 是"每 16 字节一块"而不是"整帧一个"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1815-2012 第 5.2 节（链路层帧格式）、第 5.2.2 节（LEN 语义）、
 *                         第 5.2.3 节（数据块 CRC 分段规则）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 地址为 16 位无符号（1..65519 合法，0 与 65535 为广播保留），本件只组帧不校验地址合法性
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   nCtrl   控制字节（由 FC_DL_Dnp3LinkCtrlDecode 的逆过程或上层给出）
//   nDst    目的地址 [0..65535]，低字节在前
//   nSrc    源地址 [0..65535]，低字节在前
//   aPay    用户数据（定长 32，按 nPayLen 取用）
//   nPayLen 用户数据长度 [0..32]；生产环境上限 250，本件 32 为演示容量
// 计算口径 / formula:
//   LEN = 5 + nPayLen；帧长 = 10 + nPayLen + 2·ceil(nPayLen/16)
//   头 CRC 覆盖 aFrm[1..8]；数据 CRC 覆盖每个 16 字节块的实际字节
// 调用示例 / usage:
//   bOk := FC_DL_Dnp3LinkFrameBuild(nCtrl := 16#C4, nDst := 10, nSrc := 1,
//           aPay := aApp, nPayLen := 12,
//           aFrm => aOut, nFrmLen => nFLen, bOk => bV);
// 扫描周期 / 事件驱动（发帧前组帧）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dnp3LinkFrameBuild : BOOL
VAR_INPUT
    nCtrl   : INT;
    nDst    : INT;
    nSrc    : INT;
    aPay    : ARRAY[1..32] OF BYTE;
    nPayLen : INT;
END_VAR
VAR_OUTPUT
    aFrm    : ARRAY[1..64] OF BYTE;
    nFrmLen : INT;
    bOk     : BOOL;
END_VAR
VAR
    nPos   : INT;
    nBlk   : INT;
    nBlkLen: INT;
    nRemain: INT;
    nC     : DINT;
    nI     : INT;
    nBit   : INT;
    nCrc   : DINT;
END_VAR

bOk := FALSE;
nFrmLen := 0;
FOR nI := 1 TO 64 DO
    aFrm[nI] := 0;
END_FOR;

IF (nPayLen >= 0) AND (nPayLen <= 32) AND (nDst >= 0) AND (nDst <= 65535)
   AND (nSrc >= 0) AND (nSrc <= 65535) THEN
    // 段 1｜8 字节链路头
    aFrm[1] := 16#05;
    aFrm[2] := 16#64;
    aFrm[3] := INT_TO_BYTE(5 + nPayLen);            // LEN 不含 CRC
    aFrm[4] := INT_TO_BYTE(nCtrl);
    aFrm[5] := INT_TO_BYTE(nDst MOD 256);           // 小端低字节
    aFrm[6] := INT_TO_BYTE(nDst / 256);
    aFrm[7] := INT_TO_BYTE(nSrc MOD 256);
    aFrm[8] := INT_TO_BYTE(nSrc / 256);

    // 段 2｜头 CRC（覆盖 1..8，含起始字节）
    nC := 0;
    FOR nI := 1 TO 8 DO
        nC := nC XOR BYTE_TO_INT(aFrm[nI]);
        FOR nBit := 1 TO 8 DO
            IF (nC MOD 2) = 1 THEN
                nC := (nC / 2) XOR 16#A6BC;
            ELSE
                nC := nC / 2;
            END_IF;
        END_FOR;
    END_FOR;
    nCrc := (nC XOR 16#FFFF) AND 16#FFFF;
    aFrm[9] := INT_TO_BYTE(nCrc MOD 256);
    aFrm[10] := INT_TO_BYTE(nCrc / 256);
    nPos := 11;

    // 段 3｜用户数据分块 + 每块 CRC（16 字节一块，末块可短）
    nRemain := nPayLen;
    nBlk := 0;
    WHILE (nRemain > 0) AND (nPos <= 60) DO
        IF nRemain > 16 THEN
            nBlkLen := 16;
        ELSE
            nBlkLen := nRemain;
        END_IF;

        FOR nI := 1 TO nBlkLen DO
            aFrm[nPos + nI - 1] := aPay[nBlk * 16 + nI];
        END_FOR;
        nC := 0;
        FOR nI := 1 TO nBlkLen DO
            nC := nC XOR BYTE_TO_INT(aFrm[nPos + nI - 1]);
            FOR nBit := 1 TO 8 DO
                IF (nC MOD 2) = 1 THEN
                    nC := (nC / 2) XOR 16#A6BC;
                ELSE
                    nC := nC / 2;
                END_IF;
            END_FOR;
        END_FOR;
        nCrc := (nC XOR 16#FFFF) AND 16#FFFF;

        nPos := nPos + nBlkLen;
        aFrm[nPos] := INT_TO_BYTE(nCrc MOD 256);
        aFrm[nPos + 1] := INT_TO_BYTE(nCrc / 256);
        nPos := nPos + 2;

        nRemain := nRemain - nBlkLen;
        nBlk := nBlk + 1;
    END_WHILE;

    nFrmLen := nPos - 1;
    bOk := (nRemain = 0);
END_IF;

FC_DL_Dnp3LinkFrameBuild := bOk;
END_FUNCTION
