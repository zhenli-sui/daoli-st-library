(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsMONTHTOSTRING
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU MONTH_TO_STRING ｜ License Apache-2.0
 *                         来源文件：libraries/oscat/src/13_string_functions/oscat_string_functions.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
FUNCTION MONTH_TO_STRING : STRING[10]
VAR_INPUT
    MTH : INT;
    LANG : INT;
    LX : INT;
END_VAR
VAR
    Ly : INT;
END_VAR

IF LANG = INT#0 THEN
    Ly := LANGUAGE.DEFAULT;
ELSIF LANG > LANGUAGE.LMAX THEN
    Ly := LANGUAGE.LMAX;
ELSE
    Ly := LANG;
END_IF;

MONTH_TO_STRING := '';

IF MTH >= INT#1 AND MTH <= INT#12 THEN
    CASE LX OF
        INT#0:
            MONTH_TO_STRING := LANGUAGE.MONTHS[Ly, MTH];
        INT#3:
            MONTH_TO_STRING := LANGUAGE.MONTHS3[Ly, MTH];
    END_CASE;
END_IF;

END_FUNCTION
