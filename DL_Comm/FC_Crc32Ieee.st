(*==============================================================================
 * 组件名称 (Component)  : FC_Crc32Ieee
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   IEEE 802.3 CRC32 校验；逐位计算，入口与出口均异或 0xFFFFFFFF。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 DWORD
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBuf           : ARRAY[0..255] OF BYTE  字节缓冲
//   iLen           : INT                    有效长度
// 计算口径 / formula: CRC32-IEEE = 反射式 0xEDB88320，初值与终值异或 0xFFFFFFFF
// 调用示例 / usage:
//   rRet := FC_Crc32Ieee(aBuf, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_Crc32Ieee : DWORD
VAR_INPUT
    iLen : INT;   // 有效长度
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..255] OF BYTE;   // 字节缓冲
END_VAR
VAR
    i : INT;
    j : INT;
END_VAR
    FC_Crc32Ieee := 16#FFFFFFFF;
    IF (iLen > 0) AND (iLen <= 256) THEN
        FOR i := 0 TO iLen - 1 DO
            FC_Crc32Ieee := FC_Crc32Ieee XOR BYTE_TO_DWORD(aBuf[i]);
            FOR j := 0 TO 7 DO
                IF (FC_Crc32Ieee AND 16#00000001) <> 16#00000000 THEN
                    FC_Crc32Ieee := SHR(FC_Crc32Ieee, 1) XOR 16#EDB88320;
                ELSE
                    FC_Crc32Ieee := SHR(FC_Crc32Ieee, 1);
                END_IF;
            END_FOR;
        END_FOR;
        FC_Crc32Ieee := FC_Crc32Ieee XOR 16#FFFFFFFF;
    END_IF;
END_FUNCTION
