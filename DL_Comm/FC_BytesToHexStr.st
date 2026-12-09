(*==============================================================================
 * 组件名称 (Component)  : FC_BytesToHexStr
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   字节数组转文本；**输出为十进制半字节值**（非十六进制字母），因 RuSTy 无 BYTE→CHAR 转换。需要十六进制字
 *   母时用 FC_DintToHexStr 逐字节转后拼接。输出上限 255 字符。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 STRING[255]
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBuf           : ARRAY[0..127] OF BYTE  字节缓冲
//   iLen           : INT                    有效长度
//   sSep           : STRING[1]              分隔符（空串表示不分隔）
//   bUpperCase     : BOOL                   TRUE=大写
// 计算口径 / formula: HEXTEXT = 逐字节拼高低半字节十进制字符，可插分隔符
// 调用示例 / usage:
//   rRet := FC_BytesToHexStr(aBuf, 1, 'abc', TRUE);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_BytesToHexStr : STRING[255]
VAR_INPUT
    iLen : INT;   // 有效长度
    sSep : STRING[1];   // 分隔符（空串表示不分隔）
    bUpperCase : BOOL;   // TRUE=大写
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..127] OF BYTE;   // 字节缓冲
END_VAR
VAR
    i : INT;
    iA : INT;
    iB : INT;
END_VAR
    FC_BytesToHexStr := '';
    IF (iLen > 0) AND (iLen <= 127) THEN
        FOR i := 0 TO iLen - 1 DO
            iA := BYTE_TO_INT(SHR(aBuf[i], 4) AND 16#0F);
            iB := BYTE_TO_INT(aBuf[i] AND 16#0F);
            FC_BytesToHexStr := CONCAT(FC_BytesToHexStr, DINT_TO_STRING(INT_TO_DINT(iA)));
            FC_BytesToHexStr := CONCAT(FC_BytesToHexStr, DINT_TO_STRING(INT_TO_DINT(iB)));
            IF (LEN(sSep) > 0) AND (i < iLen - 1) THEN
                FC_BytesToHexStr := CONCAT(FC_BytesToHexStr, sSep);
            END_IF;
        END_FOR;
    END_IF;
END_FUNCTION
