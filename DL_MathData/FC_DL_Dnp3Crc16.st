(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3Crc16
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·DNP3 帧层
 * 功能 (Function)       :
 *   DNP3 链路层 CRC-16：多项式 0x3D65（反射形式 0xA6BC），初值 0x0000，
 *   结果按位取反（末值 0xFFFF），输入输出均反射。这是 IEEE 1815 规定的唯一校验，
 *   与 Modbus 的 0xA001、IEC 60870 的 0x1021 都不同，三者不可互相替代。
 *   逐字节 + 逐位实现，不用查表：表占 512 字节 flash，DNP3 帧率低（百帧/秒级），
 *   位运算完全够用，且省掉表初始化顺序带来的隐式依赖。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 1815-2012 第 5.2.1 节（CRC 生成多项式与计算范围）、
 *                         附录 C 示例帧校验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 输入数组定长 ARRAY[1..32] OF BYTE；nLen 为有效字节数，越界一律返回失败而非截断计算
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   aData : 待校验字节块（定长 32，按 nLen 取前 nLen 个）
//   nLen  : 有效字节数 [0..32]；0 时返回初值取反后的 0xFFFF
// 计算口径 / formula:
//   crc = 0；每字节 crc ^= b；8 次：crc = (crc&1) ? (crc>>1)^0xA6BC : crc>>1
//   结束时 crc ^= 0xFFFF
//   内部用 DINT 保持，始终在 16 位内（每步先右移再异或，不会超过 0xFFFF）
// 调用示例 / usage:
//   bOk := FC_DL_Dnp3Crc16(aData := aHdr, nLen := 8, nCrc => nCrcVal, bOk => bV);
//   // 头 "05 64 05 C0 01 00 00 04" 的 CRC 应为 0xE2 0x79（低位在前）
// 扫描周期 / 事件驱动（收帧/组帧时算），不占周期时间
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；无查表、无动态内存
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dnp3Crc16 : BOOL
VAR_INPUT
    aData : ARRAY[1..32] OF BYTE;
    nLen  : INT;
END_VAR
VAR_OUTPUT
    nCrc  : DINT;   // 校验值 0..65535（低 16 位有效）
    bOk   : BOOL;
END_VAR
VAR
    nC   : DINT;
    nByte: INT;
    nBit : INT;
END_VAR

nCrc := 0;
bOk := FALSE;

IF (nLen < 0) OR (nLen > 32) THEN
    // 越界不计算：静默截断会让上层以为"校验过了一个更短的块"
    nCrc := 0;
ELSE
    nC := 0;
    FOR nByte := 1 TO nLen DO
        nC := nC XOR BYTE_TO_INT(aData[nByte]);
        FOR nBit := 1 TO 8 DO
            IF (nC MOD 2) = 1 THEN
                nC := (nC / 2) XOR 16#A6BC;
            ELSE
                nC := nC / 2;
            END_IF;
        END_FOR;
    END_FOR;
    nCrc := (nC XOR 16#FFFF) AND 16#FFFF;
    bOk := TRUE;
END_IF;

FC_DL_Dnp3Crc16 := bOk;
END_FUNCTION
