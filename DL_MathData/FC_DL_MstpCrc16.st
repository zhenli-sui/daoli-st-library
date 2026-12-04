(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MstpCrc16
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·BACnet MS/TP 帧层
 * 功能 (Function)       :
 *   MS/TP 帧尾 CRC-16（ISO 3309 / HDLC 变体：反射多项式 0x8408、初值 0xFFFF、
 *   结果取反）。它与 Modbus CRC16 名字相同但参数不同，混用会让每一帧都被判
 *   "校验错"，而抓包看字节完全正常——这是跨协议移植最常见的坑。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE 135-2020 第 9.9 节
 *                         （MS/TP 帧格式与 CRC-16 定义）、ISO 3309 帧校验序列
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数位运算
 * 接口约定 (Contract)   : aByte 仅取前 nLen 字节；CRC 以 DINT 返回 0..65535
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aByte[1..128] : 待校验字节（1 基，含帧头与数据，不含 CRC 自身）
//   nLen : 有效字节数 [1..128]
//   nCrc : 0..65535；发送端填 CRC 低字节在前
// 计算口径 / formula:
//   crc = 0xFFFF; 每字节 crc ^= b; 8 次：crc = (crc & 1) ? (crc>>1) ^ 0x8408 : crc>>1
//   末尾 crc ^= 0xFFFF
// 调用示例 / usage:
//   bOk := FC_DL_MstpCrc16(aByte := aFrame, nLen := 8, nCrc => nCrc);
// 扫描周期 / 每帧一次（收发各一次）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MstpCrc16 : BOOL
VAR_INPUT
    aByte : ARRAY[1..128] OF INT;   // 待校验字节
    nLen  : INT;                    // 有效长度
END_VAR
VAR_OUTPUT
    nCrc : DINT;   // [0..65535]
END_VAR
VAR
    i : INT;
    b : INT;
    nC : DINT;
END_VAR

// 段 1｜预置
nCrc := 0;
IF (nLen < 1) OR (nLen > 128) THEN
    FC_DL_MstpCrc16 := FALSE;
    RETURN;
END_IF;

// 段 2｜逐字节
nC := 65535;
FOR i := 1 TO nLen DO
    IF (aByte[i] < 0) OR (aByte[i] > 255) THEN
        FC_DL_MstpCrc16 := FALSE;
        RETURN;
    END_IF;
    nC := nC XOR aByte[i];          // 只影响低 8 位
    FOR b := 1 TO 8 DO
        IF (nC MOD 2) = 1 THEN
            nC := (nC / 2) XOR 33800;   // 0x8408 反射多项式
        ELSE
            nC := nC / 2;
        END_IF;
    END_FOR;
END_FOR;

// 段 3｜取反输出
nCrc := nC XOR 65535;
FC_DL_MstpCrc16 := TRUE;
END_FUNCTION
