(*==============================================================================
 * 组件名称 (Component)  : FC_HexStrToBytes
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   文本解析为字节数组；**仅接受十进制数字**（每两位一组，高位在前），因 RuSTy 无 CHAR→BYTE 转换，无法直接
 *   解析 A-F 十六进制字符。返回实际写入字节数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 INT
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   sHex           : STRING[255]            十进制半字节文本（每两位一组）
//   aBuf           : ARRAY[0..127] OF BYTE  输出缓冲
//   iMaxLen        : INT                    最大写入长度
// 计算口径 / formula: HEXPARSE = 每两字符转一字节；遇非法字符中断
// 调用示例 / usage:
//   rRet := FC_HexStrToBytes('abc', aBuf, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_HexStrToBytes : INT
VAR_INPUT
    sHex : STRING[255];   // 十进制半字节文本（每两位一组）
    iMaxLen : INT;   // 最大写入长度
END_VAR
VAR_IN_OUT
    aBuf : ARRAY[0..127] OF BYTE;   // 输出缓冲
END_VAR
VAR
    i : INT;
    j : INT;
    iN : INT;
    iM : INT;
    iCnt : INT;
    iA : INT;
    iB : INT;
    sA1 : STRING[1];
    sB1 : STRING[1];
END_VAR
    FC_HexStrToBytes := 0;
    iN := LEN(sHex);
    IF (iN >= 2) AND (iMaxLen > 0) AND (iMaxLen <= 128) THEN
        iCnt := 0;
        iM := 1;
        WHILE (iM + 1 <= iN) AND (iCnt < iMaxLen) DO
            sA1 := MID(sHex, iM, 1);
            sB1 := MID(sHex, iM + 1, 1);
            IF (sA1 < '0') OR (sA1 > '9') OR (sB1 < '0') OR (sB1 > '9') THEN
                EXIT;
            END_IF;
            iA := -1;
            iB := -1;
            FOR j := 0 TO 9 DO
                IF sA1 = DINT_TO_STRING(INT_TO_DINT(j)) THEN
                    iA := j;
                END_IF;
                IF sB1 = DINT_TO_STRING(INT_TO_DINT(j)) THEN
                    iB := j;
                END_IF;
            END_FOR;
            IF (iA < 0) OR (iB < 0) THEN
                EXIT;
            END_IF;
            aBuf[iCnt] := INT_TO_BYTE(iA * 16 + iB);
            iCnt := iCnt + 1;
            iM := iM + 2;
        END_WHILE;
        FC_HexStrToBytes := iCnt;
    END_IF;
END_FUNCTION
