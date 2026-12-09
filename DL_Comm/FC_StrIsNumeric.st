(*==============================================================================
 * 组件名称 (Component)  : FC_StrIsNumeric
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   判断字符串是否为合法非负数字格式；允许一处小数点且不能位于首尾，不支持符号。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   sText          : STRING[63]             输入字符串
// 计算口径 / formula: ISNUMERIC = 数字序列，可含一处小数点
// 调用示例 / usage:
//   bOk := FC_StrIsNumeric('abc');
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StrIsNumeric : BOOL
VAR_INPUT
    sText : STRING[63];   // 输入字符串
END_VAR
VAR
    i : INT;
    iN : INT;
    bFound : BOOL;
    sC : STRING[1];
END_VAR
    FC_StrIsNumeric := FALSE;
    iN := 0;
    IF LEN(sText) > 0 THEN
        bFound := TRUE;
        FOR i := 1 TO LEN(sText) DO
            sC := MID(sText, i, 1);
            IF (sC >= '0') AND (sC <= '9') THEN
                iN := iN + 1;
            ELSIF (sC = '.') AND (iN > 0) AND (i < LEN(sText)) AND (iN < 100) THEN
                iN := iN + 100;
            ELSE
                bFound := FALSE;
                EXIT;
            END_IF;
        END_FOR;
        FC_StrIsNumeric := bFound;
    END_IF;
END_FUNCTION
