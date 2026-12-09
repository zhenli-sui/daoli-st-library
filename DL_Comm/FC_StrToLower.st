(*==============================================================================
 * 组件名称 (Component)  : FC_StrToLower
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   字符串转小写；逐字符拼接，输出上限 255 字符。仅处理英文字母。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 STRING[255]
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   sText          : STRING[255]            输入字符串
// 计算口径 / formula: TOLOWER = 逐字符 A-Z 映射 a-z，其余原样
// 调用示例 / usage:
//   rRet := FC_StrToLower('abc');
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StrToLower : STRING[255]
VAR_INPUT
    sText : STRING[255];   // 输入字符串
END_VAR
VAR
    i : INT;
    sC : STRING[1];
END_VAR
    FC_StrToLower := '';
    FOR i := 1 TO LEN(sText) DO
        sC := MID(sText, i, 1);
        IF sC = 'A' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'a');
        ELSIF sC = 'B' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'b');
        ELSIF sC = 'C' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'c');
        ELSIF sC = 'D' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'd');
        ELSIF sC = 'E' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'e');
        ELSIF sC = 'F' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'f');
        ELSIF sC = 'G' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'g');
        ELSIF sC = 'H' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'h');
        ELSIF sC = 'I' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'i');
        ELSIF sC = 'J' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'j');
        ELSIF sC = 'K' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'k');
        ELSIF sC = 'L' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'l');
        ELSIF sC = 'M' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'm');
        ELSIF sC = 'N' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'n');
        ELSIF sC = 'O' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'o');
        ELSIF sC = 'P' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'p');
        ELSIF sC = 'Q' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'q');
        ELSIF sC = 'R' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'r');
        ELSIF sC = 'S' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 's');
        ELSIF sC = 'T' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 't');
        ELSIF sC = 'U' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'u');
        ELSIF sC = 'V' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'v');
        ELSIF sC = 'W' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'w');
        ELSIF sC = 'X' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'x');
        ELSIF sC = 'Y' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'y');
        ELSIF sC = 'Z' THEN
            FC_StrToLower := CONCAT(FC_StrToLower, 'z');
        ELSE
            FC_StrToLower := CONCAT(FC_StrToLower, sC);
        END_IF;
    END_FOR;
END_FUNCTION
