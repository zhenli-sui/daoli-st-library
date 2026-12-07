(*==============================================================================
 * 组件名称 (Component)  : FC_DL_APLCCOUNTCHAR
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU COUNT_CHAR ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/COUNT_CHAR.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION COUNT_CHAR : INT
VAR_INPUT
    str : STRING[STRING_LENGTH];  // Input variable of type STRING with the specified length
    chr : BYTE;                    // Input variable of type BYTE
END_VAR

VAR
    l : INT;                       // Local variable of type INT
    pt : POINTER TO BYTE;          // Local variable that is a pointer to BYTE
    pos : INT;                     // Local variable of type INT
END_VAR
PT := ADR(str);
l := LEN(str);
COUNT_CHAR := 0;
FOR pos := 1 TO l DO
	IF pt^ = CHR THEN COUNT_CHAR := COUNT_CHAR + 1; END_IF;
    PT := PT + 1;
END_FOR;


(* revision history
hm	29. feb 2008	rev 1.0
	original version

hm	29. mar. 2008	rev 1.1
	changed STRING to STRING(STRING_LENGTH)
*)

END_FUNCTION
