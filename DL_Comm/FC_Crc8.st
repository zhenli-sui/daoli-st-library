(*==============================================================================
 * 组件名称 (Component)  : FC_Crc8
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   通用参数化 CRC8；逐位计算，多项式与初值由调用方给。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BYTE
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBuf           : ARRAY[0..255] OF BYTE  字节缓冲
//   iLen           : INT                    有效长度
//   byPoly         : BYTE                   生成多项式
//   byInit         : BYTE                   初始值
// 计算口径 / formula: CRC8 = 逐位反射式移位异或
// 调用示例 / usage:
//   rRet := FC_Crc8(aBuf, 1, 16#01, 16#01);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_Crc8 : BYTE
VAR_INPUT
    iLen : INT;   // 有效长度
    byPoly : BYTE;   // 生成多项式
    byInit : BYTE;   // 初始值
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..255] OF BYTE;   // 字节缓冲
END_VAR
VAR
    i : INT;
    j : INT;
END_VAR
    FC_Crc8 := byInit;
    IF (iLen > 0) AND (iLen <= 256) THEN
        FOR i := 0 TO iLen - 1 DO
            FC_Crc8 := FC_Crc8 XOR aBuf[i];
            FOR j := 0 TO 7 DO
                IF (FC_Crc8 AND 16#80) <> 16#00 THEN
                    FC_Crc8 := SHL(FC_Crc8, 1) XOR byPoly;
                ELSE
                    FC_Crc8 := SHL(FC_Crc8, 1);
                END_IF;
            END_FOR;
        END_FOR;
    END_IF;
END_FUNCTION
