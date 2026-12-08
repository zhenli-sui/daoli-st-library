(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Axc2CLICK
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/aixocat/aixocat ｜ 原 POU CLICK ｜ License MIT
 *                         来源文件：AixOCAT-master/OSCAT/OSCAT/OSCAT/oscat_building/POUs/electrical/CLICK.TcPOU
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：SW_RECONFIG
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_Axc2CLICK
VAR_INPUT
	in : BOOL;
END_VAR
VAR_OUTPUT
	Q : BOOL;
	single : BOOL;
	double : BOOL;
	triple : BOOL;
	status: BYTE;
END_VAR
VAR_INPUT
	T_debounce : TIME := t#10ms;
	T_short : TIME := t#200ms;
	T_pause : TIME := t#500ms;
	T_reconfig : TIME := t#1m;
END_VAR
VAR
	s_in : SW_RECONFIG;
	tx: TIME;
	state: INT;
	last: TIME;
END_VAR

(*
version 2.0	28. dec. 2008
programmer 	oscat
tested by		oscat

FB_DL_Axc2CLICK checks an input for single, double or tripple FB_DL_Axc2CLICK and sets the corresponding output single, doulbe or triple for the time the input stays high at the last FB_DL_Axc2CLICK.
the maximum high and low time for a FB_DL_Axc2CLICK can be configured with setup variables.
the input configures itself to be high or low active depending on which state the input stays longer than t_reconfig.

*)
(* reconfiguration and debounce circuitry *)
s_in(in := in, TD := T_debounce, TR := T_reconfig);

(* read system time *)
tx := DWORD_TO_TIME(T_PLC_MS());

(* count the mumber of clicks *)
IF s_in.Q XOR Q THEN
	last := tx;
	IF s_in.Q THEN state := state + 1; END_IF;
END_IF;
Q := s_in.Q;

(* set outputs *)
IF state > 0 THEN
	IF (Q AND tx - last > t_short) OR (NOT Q AND tx - last > t_pause) THEN
		CASE state OF
			1:	single := TRUE;
				status := 111;
			2:	double := TRUE;
				status := 112;
			3:	triple := TRUE;
				status := 113;
		END_CASE;
		state := 0;
	END_IF;
ELSIF NOT q THEN
	single := FALSE;
	double := FALSE;
	triple := FALSE;
	status := 110;
	last := tx;
	state := 0;
END_IF;

(* revision history

15 Feb 2007	rev 1.0	hm
	created original version

18.5.2007	rev 1.1 hm
	corrected an error while execution would stop after t_reconfig elapsed.

15.9.2007	rev 1.2 hm
	replaced Time() with T_PLC_MS for compatibility and performance reasons

28. dec. 2008	rev 2.0
	rewritten using modular approach

*)
END_FUNCTION_BLOCK

