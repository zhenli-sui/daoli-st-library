(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcPULSELENGTH
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU PULSE_LENGTH ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_building/POUs/electrical/PULSE_LENGTH.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK PULSE_LENGTH
VAR_INPUT
	in : BOOL;
END_VAR
VAR_OUTPUT
	short : BOOL;
	middle : BOOL;
	long : BOOL;
END_VAR
VAR_INPUT CONSTANT
	T_short : TIME := t#100ms;
	T_long : TIME := t#1s;
END_VAR
VAR
	tx : TIME;
	tn: TIME;
	edge : BOOL;
END_VAR

(*
version 1.1	15 sep 2007
programmer 	oscat
tested by	oscat

Pulse_length indicates on 3 outputs if an input pulse had been shorter than T_short (short = True), longer than T_long (long = True) or between T_short and T_long (middle = True).

*)
(* read system time *)
tx := DWORD_TO_TIME(T_PLC_MS());

(* reset outputs, they should only be active 1 cycle *)
short := FALSE;
Middle := FALSE;
long := FALSE;

(* detect rising edge *)
IF in AND NOT edge THEN
	edge := TRUE;
	tn := tx;

(* detect for falling edge *)
ELSIF NOT in AND edge THEN
	edge := FALSE;
	tn := tx - tn;
	IF tn < t_short THEN
		short := TRUE;
	ELSIF tn > t_long THEN
		long := TRUE;
	ELSE
		Middle := TRUE;
	END_IF;

(* generate long pulse as soon as T_long is reached *)
ELSIF in AND tx - tn > t_long THEN
	long := TRUE;
END_IF;


(* revision history

hm	15. feb 2006	rev 1.0
	original version

hm	15 sep 2007		rev 1.1
	replaced Time() with T_PLC_MS for compatibility and performance reasons

*)
END_FUNCTION_BLOCK
