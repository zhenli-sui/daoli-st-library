(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcFBIntegrate
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU FB_Integrate ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_basic/POUs/Engineering/Control/FB_Integrate.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_Integrate
VAR_INPUT
	run : BOOL 	:= TRUE;	// Set true for running integration
	in 	: REAL;				// integrated value
	K 	: REAL 	:= 1.0;		// factor
	RST	: BOOL  :=FALSE;	// set true for reinitialization
	inStart : REAL :=0; 		// start value
END_VAR

VAR_OUTPUT
	out 	: REAL;
END_VAR

VAR
	in_last : REAL;
	init: BOOL;
	last: TIME;
	tx: TIME;
END_VAR
(*read system time *)
tx := TIME();

//reset integration
IF RST = TRUE THEN
	init := FALSE;	
	out := inStart;
END_IF

IF NOT init THEN	//init last_in and skip integration for the first run
	init := TRUE;
	in_last := in;
	out := inStart;
ELSIF run THEN
	out := (in + in_last) * 0.5E-3 * TIME_TO_REAL(tx-last) * K + out;	//integration with trapezoidal rule
	in_last := in;
END_IF;
last := tx;	//save last time

(*
aku 24.09.2019: first implementation
*)
END_FUNCTION_BLOCK
