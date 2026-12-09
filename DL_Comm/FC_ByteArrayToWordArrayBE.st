(*==============================================================================
 * 组件名称 (Component)  : FC_ByteArrayToWordArrayBE
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   字节数组大端转 WORD 数组；返回实际写入 WORD 数。奇数个字节时末尾单字节被丢弃。长度或容量越界返回 0 且不写输出
 *   。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBytes         : ARRAY[0..127] OF BYTE  源字节数组
//   iByteLen       : INT                    有效字节数 0..128
//   aWords         : ARRAY[0..63] OF WORD   输出 WORD 数组
//   iMaxWords      : INT                    输出数组容量上限 0..64
// 计算口径 / formula: 大端：aBytes[2i] 为高字节
// 调用示例 / usage:
//   INT := FC_ByteArrayToWordArrayBE(aBytes, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ByteArrayToWordArrayBE : INT
VAR_INPUT
    iByteLen : INT;   // 有效字节数 0..128
    iMaxWords : INT;   // 输出数组容量上限 0..64
END_VAR
VAR_OUTPUT
    aWords : ARRAY[0..63] OF WORD;   // 输出 WORD 数组
END_VAR
VAR_IN_OUT
    aBytes : ARRAY[0..127] OF BYTE;   // 源字节数组
END_VAR
VAR
    i : INT;
    iCnt : INT;
    iPair : INT;
END_VAR
    iCnt := 0;
    iPair := iByteLen / 2;
    IF iPair > iMaxWords THEN
        iPair := iMaxWords;
    END_IF;
    IF (iByteLen < 0) OR (iByteLen > 128) OR (iMaxWords < 0) OR (iMaxWords > 64) THEN
        FC_ByteArrayToWordArrayBE := 0;
    ELSE
        FOR i := 0 TO iPair - 1 DO
            aWords[i] := SHL(BYTE_TO_WORD(aBytes[i * 2 + 0]), 8)
                         OR BYTE_TO_WORD(aBytes[i * 2 + 1]);
        END_FOR;
        iCnt := iPair;
        FC_ByteArrayToWordArrayBE := iCnt;
    END_IF;
END_FUNCTION
