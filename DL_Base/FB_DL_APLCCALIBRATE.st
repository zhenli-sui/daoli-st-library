(*==============================================================================
 * 组件名称 (Component)  : FB_DL_APLCCALIBRATE
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU CALIBRATE ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/CALIBRATE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK CALIBRATE
VAR_INPUT
    X : REAL;
    CO : BOOL;
    CS : BOOL;
    Y_Offset : REAL; (* input_constant *)
    Y_Scale : REAL;  (* input_constant *)
END_VAR

VAR_OUTPUT
    Y : REAL;
END_VAR

VAR RETAIN
    offset : REAL;
    Scale : REAL := 1.0; (* initial value *)
END_VAR
(* check for calibration *)
IF CO THEN
	OFFSET := Y_Offset - X;
ELSIF CS THEN
	SCALE := Y_scale / (X + OFFSET);
END_IF;
(* calculate output *)
Y := (X + OFFSET) * SCALE;


(* revision history
hm 22.2.2007		rev 1.2
	changed VAR RETAIN PERSISTENT to VAR RETAIN for better compatibility
	wago lon contollers do not support persisitent

hm	11. mar. 2009	rev 1.3
	changed real constants to use dot syntax

*)

END_FUNCTION_BLOCK
