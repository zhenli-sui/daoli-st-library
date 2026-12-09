(*==============================================================================
 * 组件名称 (Component)  : FC_StrEqualsIgnoreCase
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   忽略大小写字符串比较；长度不同直接返回 FALSE。仅处理英文字母大小写。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   sA             : STRING[255]            字符串 A
//   sB             : STRING[255]            字符串 B
// 计算口径 / formula: 逐字符比对，仅允许 a-z 与 A-Z 配对等价
// 调用示例 / usage:
//   bOk := FC_StrEqualsIgnoreCase('abc', 'abc');
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StrEqualsIgnoreCase : BOOL
VAR_INPUT
    sA : STRING[255];   // 字符串 A
    sB : STRING[255];   // 字符串 B
END_VAR
VAR
    i : INT;
    bFound : BOOL;
    sA1 : STRING[1];
    sB1 : STRING[1];
END_VAR
    FC_StrEqualsIgnoreCase := FALSE;
    IF LEN(sA) = LEN(sB) THEN
        bFound := TRUE;
        FOR i := 1 TO LEN(sA) DO
            sA1 := MID(sA, i, 1);
            sB1 := MID(sB, i, 1);
            IF sA1 <> sB1 THEN
                IF NOT (((sA1 = 'a') OR (sA1 = 'b') OR (sA1 = 'c') OR (sA1 = 'd') OR (sA1 = 'e')
                    OR (sA1 = 'f') OR (sA1 = 'g') OR (sA1 = 'h') OR (sA1 = 'i') OR (sA1 = 'j')
                    OR (sA1 = 'k') OR (sA1 = 'l') OR (sA1 = 'm') OR (sA1 = 'n') OR (sA1 = 'o')
                    OR (sA1 = 'p') OR (sA1 = 'q') OR (sA1 = 'r') OR (sA1 = 's') OR (sA1 = 't')
                    OR (sA1 = 'u') OR (sA1 = 'v') OR (sA1 = 'w') OR (sA1 = 'x') OR (sA1 = 'y')
                    OR (sA1 = 'z')) AND ((sB1 = 'A') OR (sB1 = 'B') OR (sB1 = 'C') OR (sB1 = 'D')
                    OR (sB1 = 'E') OR (sB1 = 'F') OR (sB1 = 'G') OR (sB1 = 'H') OR (sB1 = 'I')
                    OR (sB1 = 'J') OR (sB1 = 'K') OR (sB1 = 'L') OR (sB1 = 'M') OR (sB1 = 'N')
                    OR (sB1 = 'O') OR (sB1 = 'P') OR (sB1 = 'Q') OR (sB1 = 'R') OR (sB1 = 'S')
                    OR (sB1 = 'T') OR (sB1 = 'U') OR (sB1 = 'V') OR (sB1 = 'W') OR (sB1 = 'X')
                    OR (sB1 = 'Y') OR (sB1 = 'Z'))) THEN
                    bFound := FALSE;
                    EXIT;
                END_IF;
            END_IF;
        END_FOR;
        FC_StrEqualsIgnoreCase := bFound;
    END_IF;
END_FUNCTION
