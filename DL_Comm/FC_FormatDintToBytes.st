(*==============================================================================
 * 组件名称 (Component)  : FC_FormatDintToBytes
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   非负双整型格式化为十进制 ASCII 写入字节数组；返回实际写入字节数，负数按 0 处理。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   diVal          : DINT                   待格式化值（非负）
//   aBuf           : ARRAY[0..63] OF BYTE   输出缓冲
//   iStart         : INT                    起始下标
//   iMaxLen        : INT                    最大写入长度
// 计算口径 / formula: FORMAT = 逐位取模写低位后反转；返回写入字节数
// 调用示例 / usage:
//   rRet := FC_FormatDintToBytes(1, aBuf, 1, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_FormatDintToBytes : INT
VAR_INPUT
    diVal : DINT;   // 待格式化值（非负）
    iStart : INT;   // 起始下标
    iMaxLen : INT;   // 最大写入长度
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..63] OF BYTE;   // 输出缓冲
END_VAR
VAR
    i : INT;
    iCnt : INT;
    iM : INT;
    diAcc : DINT;
END_VAR
    FC_FormatDintToBytes := 0;
    IF (iStart >= 0) AND (iMaxLen > 0) AND (iStart + iMaxLen <= 64) THEN
        diAcc := diVal;
        IF diAcc < 0 THEN
            diAcc := 0;
        END_IF;
        iCnt := 0;
        IF diAcc = 0 THEN
            aBuf[iStart] := 16#30;
            iCnt := 1;
        ELSE
            WHILE (diAcc > 0) AND (iCnt < iMaxLen) DO
                aBuf[iStart + iCnt] := INT_TO_BYTE(DINT_TO_INT(diAcc MOD 10) + 48);
                diAcc := diAcc / 10;
                iCnt := iCnt + 1;
            END_WHILE;
            FOR i := 0 TO (iCnt / 2) - 1 DO
                iM := BYTE_TO_INT(aBuf[iStart + i]);
                aBuf[iStart + i] := aBuf[iStart + iCnt - 1 - i];
                aBuf[iStart + iCnt - 1 - i] := INT_TO_BYTE(iM);
            END_FOR;
        END_IF;
        FC_FormatDintToBytes := iCnt;
    END_IF;
END_FUNCTION
