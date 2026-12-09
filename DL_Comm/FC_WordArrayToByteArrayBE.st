(*==============================================================================
 * 组件名称 (Component)  : FC_WordArrayToByteArrayBE
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   WORD 数组大端转字节数组；返回实际写入字节数。长度或容量越界返回 0 且不写输出。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aWords         : ARRAY[0..63] OF WORD   源 WORD 数组
//   iWordLen       : INT                    有效 WORD 数 0..64
//   aBytes         : ARRAY[0..127] OF BYTE  输出字节数组
//   iMaxBytes      : INT                    输出数组容量上限 0..128
// 计算口径 / formula: 大端：aBytes[2i] 取高字节
// 调用示例 / usage:
//   INT := FC_WordArrayToByteArrayBE(aWords, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_WordArrayToByteArrayBE : INT
VAR_INPUT
    iWordLen : INT;   // 有效 WORD 数 0..64
    iMaxBytes : INT;   // 输出数组容量上限 0..128
END_VAR
VAR_OUTPUT
    aBytes : ARRAY[0..127] OF BYTE;   // 输出字节数组
END_VAR
VAR_IN_OUT
    aWords : ARRAY[0..63] OF WORD;   // 源 WORD 数组
END_VAR
VAR
    i : INT;
    iCnt : INT;
    iPair : INT;
END_VAR
    iCnt := 0;
    IF (iWordLen < 0) OR (iWordLen > 64) OR (iMaxBytes < 0) OR (iMaxBytes > 128) THEN
        FC_WordArrayToByteArrayBE := 0;
    ELSE
        iPair := iWordLen;
        IF iPair * 2 > iMaxBytes THEN
            iPair := iMaxBytes / 2;
        END_IF;
        FOR i := 0 TO iPair - 1 DO
            aBytes[i * 2 + 0] := WORD_TO_BYTE(SHR(aWords[i], 8) AND WORD#16#FF);
            aBytes[i * 2 + 1] := WORD_TO_BYTE(aWords[i] AND WORD#16#FF);
        END_FOR;
        iCnt := iPair * 2;
        FC_WordArrayToByteArrayBE := iCnt;
    END_IF;
END_FUNCTION
