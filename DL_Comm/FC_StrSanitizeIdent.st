(*==============================================================================
 * 组件名称 (Component)  : FC_StrSanitizeIdent
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   将非法字符替换为下划线生成安全标识符；自足实现。不处理首字符为数字的情况。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 STRING[63]
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   sText          : STRING[63]             输入字符串
// 计算口径 / formula: SANITIZE = 字母数字下划线保留，其余替换为 '_'
// 调用示例 / usage:
//   rRet := FC_StrSanitizeIdent('abc');
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StrSanitizeIdent : STRING[63]
VAR_INPUT
    sText : STRING[63];   // 输入字符串
END_VAR
VAR
    i : INT;
    sC : STRING[1];
END_VAR
    FC_StrSanitizeIdent := '';
    FOR i := 1 TO LEN(sText) DO
        sC := MID(sText, i, 1);
        IF ((sC >= '0') AND (sC <= '9')) OR ((sC >= 'A') AND (sC <= 'Z'))
            OR ((sC >= 'a') AND (sC <= 'z')) OR (sC = '_') THEN
            FC_StrSanitizeIdent := CONCAT(FC_StrSanitizeIdent, sC);
        ELSE
            FC_StrSanitizeIdent := CONCAT(FC_StrSanitizeIdent, '_');
        END_IF;
    END_FOR;
END_FUNCTION
