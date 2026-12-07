(*==============================================================================
 * 组件名称 (Component)  : FC_DL_APLCSCALEX4
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU SCALE_X4 ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/SCALE_X4.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SCALE_X4 : REAL
VAR_INPUT
    IN1 : BOOL;
    IN2 : BOOL;
    IN3 : BOOL;
    IN4 : BOOL;
    K : REAL;
    O : REAL;
    IN1_MIN : REAL; // input_constant
    IN1_MAX : REAL := 1000.0; // input_constant
    IN2_MIN : REAL; // input_constant
    IN2_MAX : REAL := 1000.0; // input_constant
    IN3_MIN : REAL; // input_constant
    IN3_MAX : REAL := 1000.0; // input_constant
    IN4_MIN : REAL; // input_constant
    IN4_MAX : REAL := 1000.0; // input_constant
END_VAR
SCALE_X4 := (SEL(IN1,IN1_MIN, IN1_MAX) + SEL(IN2, IN2_MIN, IN2_MAX)+SEL(IN3, IN3_MIN, IN3_MAX)+ SEL(IN4, IN4_MIN, IN4_MAX)) * k + o;


(* revision history
hm	19. jan. 2008	rev 1.0
	original version

hm	26. oct. 2008	rev 1.1
	optimized code
*)

END_FUNCTION
