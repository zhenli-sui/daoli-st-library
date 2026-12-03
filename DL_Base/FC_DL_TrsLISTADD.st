(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsLISTADD
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU LIST_ADD ｜ License Apache-2.0
 *                         来源文件：libraries/oscat/src/26_list_processing/oscat_list_processing.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
FUNCTION LIST_ADD : BOOL
VAR_INPUT
    SEP : BYTE;
    INS : STRING[LIST_LENGTH];
END_VAR
VAR_IN_OUT
    LIST : STRING[LIST_LENGTH];
END_VAR
VAR
    SepText : STRING[4];
    Candidate : STRING[LIST_LENGTH];
END_VAR

SepText := CHR_TO_STRING(C := SEP);
Candidate := CONCAT(IN1 := LIST, IN2 := CONCAT(IN1 := SepText, IN2 := INS));
IF LEN(Candidate) > LIST_LENGTH THEN
    LIST_ADD := FALSE;
ELSE
    LIST := Candidate;
    LIST_ADD := TRUE;
END_IF;

END_FUNCTION
