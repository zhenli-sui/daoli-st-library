(*==============================================================================
 * 组件名称 (Component)  : FC_StrToUpper
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   字符串转大写；逐字符拼接，输出上限 255 字符。仅处理英文字母。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 STRING[255]
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   sText          : STRING[255]            输入字符串
// 计算口径 / formula: TOUPPER = 逐字符 a-z 映射 A-Z，其余原样
// 调用示例 / usage:
//   rRet := FC_StrToUpper('abc');
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StrToUpper : STRING[255]
VAR_INPUT
    sText : STRING[255];   // 输入字符串
END_VAR
VAR
    i : INT;
    sC : STRING[1];
END_VAR
    FC_StrToUpper := '';
    FOR i := 1 TO LEN(sText) DO
        sC := MID(sText, i, 1);
        IF sC = 'a' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'A');
        ELSIF sC = 'b' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'B');
        ELSIF sC = 'c' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'C');
        ELSIF sC = 'd' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'D');
        ELSIF sC = 'e' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'E');
        ELSIF sC = 'f' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'F');
        ELSIF sC = 'g' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'G');
        ELSIF sC = 'h' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'H');
        ELSIF sC = 'i' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'I');
        ELSIF sC = 'j' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'J');
        ELSIF sC = 'k' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'K');
        ELSIF sC = 'l' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'L');
        ELSIF sC = 'm' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'M');
        ELSIF sC = 'n' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'N');
        ELSIF sC = 'o' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'O');
        ELSIF sC = 'p' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'P');
        ELSIF sC = 'q' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'Q');
        ELSIF sC = 'r' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'R');
        ELSIF sC = 's' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'S');
        ELSIF sC = 't' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'T');
        ELSIF sC = 'u' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'U');
        ELSIF sC = 'v' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'V');
        ELSIF sC = 'w' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'W');
        ELSIF sC = 'x' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'X');
        ELSIF sC = 'y' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'Y');
        ELSIF sC = 'z' THEN
            FC_StrToUpper := CONCAT(FC_StrToUpper, 'Z');
        ELSE
            FC_StrToUpper := CONCAT(FC_StrToUpper, sC);
        END_IF;
    END_FOR;
END_FUNCTION
