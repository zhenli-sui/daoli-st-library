(*==============================================================================
 * 组件名称 (Component)  : FB_DL_APLCSH
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU SH ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/SH.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK SH
VAR_INPUT
    in : REAL;    (* Input Real Variable *)
    CLK : BOOL;   (* Clock Input Variable *)
END_VAR

VAR_OUTPUT
    out : REAL;   (* Output Real Variable *)
    trig : BOOL;  (* Output BOOL Variable *)
END_VAR

VAR
    edge : BOOL;  (* Local BOOL Variable *)
END_VAR
IF clk AND NOT edge THEN
	out := in;
	trig := TRUE;
ELSE;
	trig := FALSE;
END_IF;
edge := clk;

(* revision history

hm 16.1.2007	rev 1.1
	added trig output

*)

END_FUNCTION_BLOCK
