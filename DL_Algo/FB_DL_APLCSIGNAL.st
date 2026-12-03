(*==============================================================================
 * 组件名称 (Component)  : FB_DL_APLCSIGNAL
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU SIGNAL ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/SIGNAL.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK SIGNAL
VAR_INPUT
    IN : BOOL;  
    SIG : BYTE;  
    TS : TIME;  
END_VAR

VAR_OUTPUT
    Q : BOOL;  
END_VAR

VAR
    tx : DWORD;  
    step : BYTE;  
END_VAR

VAR CONSTANT
    one : BYTE := 1;  
END_VAR
IF in THEN
	(* an alarm is present read system time first *)
	tx := T_PLC_MS();
	(* calculate the step counter which is the lowest 3 bits of (time / ts) *)
	IF ts > t#0s THEN
		step := DWORD_TO_BYTE(tx / TIME_TO_DWORD(ts) AND 16#0000_0007);
	ELSE
		step := DWORD_TO_BYTE(SHR(tx,7) AND 16#0000_0007);
	END_IF;
	(* convert the value 0-7 in step into one bit only (bit 0-7) *)
	step := SHL(one,step);
	(* generate the output signal *)
	Q := (step AND sig) > 0;
ELSE
	Q := FALSE;
END_IF;

(* revision history
hm	13.12.2007		rev 1.0
	original version

*)

END_FUNCTION_BLOCK
