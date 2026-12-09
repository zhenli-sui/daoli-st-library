(*==============================================================================
 * 组件名称 (Component)  : FC_DintToHexStr
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   DWORD 转固定位数十六进制字符串；自足实现，位数越界按 8 位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 STRING[16]
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   dwVal          : DWORD                  源值
//   iDigits        : INT                    输出位数 1..8
//   bUpperCase     : BOOL                   TRUE=大写
// 计算口径 / formula: HEXSTR = 自高位向低位逐半字节取字符，内联展开
// 调用示例 / usage:
//   rRet := FC_DintToHexStr(16#01, 1, TRUE);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_DintToHexStr : STRING[16]
VAR_INPUT
    dwVal : DWORD;   // 源值
    iDigits : INT;   // 输出位数 1..8
    bUpperCase : BOOL;   // TRUE=大写
END_VAR
VAR
    i : INT;
    iN : INT;
    iM : INT;
END_VAR
    FC_DintToHexStr := '';
    IF (iDigits < 1) OR (iDigits > 8) THEN
        iN := 8;
    ELSE
        iN := iDigits;
    END_IF;
    FOR i := iN - 1 TO 0 BY -1 DO
        iM := DWORD_TO_INT(SHR(dwVal, i * 4) AND 16#0000000F);
        IF iM < 10 THEN
            FC_DintToHexStr := CONCAT(FC_DintToHexStr, DINT_TO_STRING(INT_TO_DINT(iM)));
        ELSIF bUpperCase THEN
            IF iM = 10 THEN
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'A');
            ELSIF iM = 11 THEN
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'B');
            ELSIF iM = 12 THEN
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'C');
            ELSIF iM = 13 THEN
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'D');
            ELSIF iM = 14 THEN
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'E');
            ELSE
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'F');
            END_IF;
        ELSE
            IF iM = 10 THEN
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'a');
            ELSIF iM = 11 THEN
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'b');
            ELSIF iM = 12 THEN
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'c');
            ELSIF iM = 13 THEN
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'd');
            ELSIF iM = 14 THEN
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'e');
            ELSE
                FC_DintToHexStr := CONCAT(FC_DintToHexStr, 'f');
            END_IF;
        END_IF;
    END_FOR;
END_FUNCTION
