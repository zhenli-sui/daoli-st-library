(*==============================================================================
 * 组件名称 (Component)  : FC_DL_l4tcCheckPointer
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/mbc-engineering/log4TC ｜ 原 POU CheckPointer ｜ License Apache-2.0
 *                         来源文件：source/TwinCat_Lib/log4tc/log4tc/log4Tc_Tester/POUs/CheckPointer.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(1) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-l4tc
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(*
:Description: Definition of available log levels. 

The log levels are ordered. ``eTrace`` has the lowest priority, ``eFatal`` has the
highest priority.

===============
Log Level Usage
===============

Is is recommended to build a guidline for consistent use of the log level. A example
could be the following:

:eFatal: The fatal level should be used for any error which will to malfunction of the most
	part of the program. Log message of this type must be handled immedialtely.
	
	Example: A Safety controller could not be initialised

:eError: The error level should be used when the program cannot continue to work properly.
	Normally this means that a operator/user has to be alerted and something has to
	be fixed.

	Example: Communication errors, something stops a process

:eWarn: The warn level should be used when some expected condition has happend, but the
	software can proceed in some way or the operation can be repeated later. Normaly
	the warn level should be read by the user/operator at some time, not necessarly 
	immediately.

	Example: Cannot connect to some external system (but will repeat to try)

:eInfo: The info level should track some of the import state changes in the programm. This
	information can be used by the user/operator on demand to track a problem.

	Example: A state of a state-machine has changed, a new recipe has been loaded

:eDebug: The info level should track of the some internals, normally only of importance to
	developers.

:eTrace: The trace level should be used to track some internal processing. This is rarely
	used, even by developers, mostly to track some difficult problem.

*)
{attribute 'qualified_only'}
{attribute 'strict'}
{attribute 'to_string'}
TYPE E_LogLevel :
(
	eTrace 	:= 0,	(* Trace log level. *)
	eDebug 	:= 1,	(* Debug log level. *)
	eInfo	:= 2,	(* Info log level. *)
	eWarn	:= 3,	(* Warn log level. *)
	eError	:= 4,	(* Error log level. *)
	eFatal	:= 5	(* Fatal log level. *)
) UINT;
END_TYPE

// Implicitly generated code : DO NOT EDIT
FUNCTION CheckPointer : POINTER TO BYTE
VAR_INPUT 
	ptToTest : POINTER TO BYTE; // Destination address of the pointer
	iSize : DINT;		        // Size of the type the pointer points to. (e.g: 20 for POINTER TO ARRAY [0..9] OF INT) 
	iGran : DINT;		        // Granularity of the pointer access. This is the size of the biggest non-structured data type in the type the pointer points to. (e.g: 2 for POINTER TO ARRAY [0..9] OF INT)
	bWrite: BOOL;		        // Indicates read or write Access. TRUE = write access.
END_VAR
IF ptToTest = 0 THEN
	F_LogLA3(E_LogLevel.eFatal, 'CheckPointer', 'Check pointer exception: {iSize} {iGran} {bWrite}', iSize, iGran, bWrite);
END_IF
CheckPointer := ptToTest;

END_FUNCTION
