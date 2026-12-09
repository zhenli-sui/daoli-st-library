(*==============================================================================
 * 组件名称 (Component)  : FC_BytesTrimSpaces
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   剔除首尾空白字符；返回有效长度并**更新 iStart**，全空白时返回 0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBuf           : ARRAY[0..255] OF BYTE  字节缓冲
//   iStart         : INT                    有效起始下标（会被更新）
//   iLen           : INT                    待修剪长度
// 计算口径 / formula: TRIM = 两端收缩后返回有效长度并更新 iStart
// 调用示例 / usage:
//   rRet := FC_BytesTrimSpaces(aBuf, iStart, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_BytesTrimSpaces : INT
VAR_INPUT
    iLen : INT;   // 待修剪长度
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..255] OF BYTE;   // 字节缓冲
    iStart : INT;   // 有效起始下标（会被更新）
END_VAR
VAR
    i : INT;
    iN : INT;
    iM : INT;
END_VAR
    FC_BytesTrimSpaces := 0;
    IF (iStart >= 0) AND (iLen > 0) AND (iStart + iLen <= 256) THEN
        iN := iStart;
        iM := iStart + iLen - 1;
        WHILE (iN <= iM) AND ((aBuf[iN] = 16#20) OR (aBuf[iN] = 16#09)
            OR (aBuf[iN] = 16#0A) OR (aBuf[iN] = 16#0D)) DO
            iN := iN + 1;
        END_WHILE;
        WHILE (iM >= iN) AND ((aBuf[iM] = 16#20) OR (aBuf[iM] = 16#09)
            OR (aBuf[iM] = 16#0A) OR (aBuf[iM] = 16#0D)) DO
            iM := iM - 1;
        END_WHILE;
        IF iM >= iN THEN
            iStart := iN;
            FC_BytesTrimSpaces := iM - iN + 1;
        ELSE
            iStart := iN;
            FC_BytesTrimSpaces := 0;
        END_IF;
    END_IF;
END_FUNCTION
