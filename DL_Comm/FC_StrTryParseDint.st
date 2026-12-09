(*==============================================================================
 * 组件名称 (Component)  : FC_StrTryParseDint
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   安全解析字符串为 DINT；支持可选前导负号，遇非法字符返回 FALSE。未做溢出保护。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   sText          : STRING[63]             输入字符串
//   diOut          : DINT                   解析结果
// 计算口径 / formula: STRTOL = 可选负号 + 逐字符按 DINT_TO_STRING 反向匹配取数字；非法返回 FALSE
// 调用示例 / usage:
//   bOk := FC_StrTryParseDint('abc');
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StrTryParseDint : BOOL
VAR_INPUT
    sText : STRING[63];   // 输入字符串
END_VAR
VAR_OUTPUT
    diOut : DINT;   // 解析结果
END_VAR
VAR
    i : INT;
    j : INT;
    iN : INT;
    iM : INT;
    diAcc : DINT;
    bFound : BOOL;
    sC : STRING[1];
END_VAR
    diOut := 0;
    FC_StrTryParseDint := FALSE;
    iN := 0;
    IF LEN(sText) > 0 THEN
        IF MID(sText, 1, 1) = '-' THEN
            iN := 1;
        END_IF;
        diAcc := 0;
        bFound := FALSE;
        FOR i := iN + 1 TO LEN(sText) DO
            sC := MID(sText, i, 1);
            iM := -1;
            FOR j := 0 TO 9 DO
                IF sC = DINT_TO_STRING(INT_TO_DINT(j)) THEN
                    iM := j;
                    EXIT;
                END_IF;
            END_FOR;
            IF iM >= 0 THEN
                diAcc := diAcc * 10 + INT_TO_DINT(iM);
                bFound := TRUE;
            ELSE
                bFound := FALSE;
                EXIT;
            END_IF;
        END_FOR;
        IF bFound THEN
            IF iN = 1 THEN
                diOut := -diAcc;
            ELSE
                diOut := diAcc;
            END_IF;
            FC_StrTryParseDint := TRUE;
        END_IF;
    END_IF;
END_FUNCTION
