(*==============================================================================
 * 组件名称 (Component)  : FC_DL_l4tcFLogLA9C
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/mbc-engineering/log4TC ｜ 原 POU F_LogLA9C ｜ License Apache-2.0
 *                         来源文件：source/TwinCat_Lib/log4tc/log4tc/mbc_Log4TC/API/Simple/Any/F_LogLA9C.TcPOU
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

FUNCTION F_LogLA9C 
VAR_INPUT
	eLogLevel		: E_LogLevel;
	sLogger			: T_MaxString;
	sMessage		: T_MaxString;
	aArg1			: ANY;
	aArg2			: ANY;
	aArg3			: ANY;
	aArg4			: ANY;
	aArg5			: ANY;
	aArg6			: ANY;
	aArg7			: ANY;
	aArg8			: ANY;
	aArg9			: ANY;
	iContextBuilder	: I_ContextBuilder;
END_VAR
VAR 
	aEmptyArg		: BYTE;
END_VAR
F_LogA(
	eLogLevel,
	sLogger,
	sMessage,
	9,
	aArg1,
	aArg2,
	aArg3,
	aArg4,
	aArg5,
	aArg6,
	aArg7,
	aArg8,
	aArg9,
	aEmptyArg,
	iContextBuilder
);

END_FUNCTION
