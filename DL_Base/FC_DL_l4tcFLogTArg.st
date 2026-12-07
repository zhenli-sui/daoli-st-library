(*==============================================================================
 * 组件名称 (Component)  : FC_DL_l4tcFLogTArg
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/mbc-engineering/log4TC ｜ 原 POU F_LogTArg ｜ License Apache-2.0
 *                         来源文件：source/TwinCat_Lib/log4tc/log4tc/mbc_Log4TC/POUs/F_LogTArg.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(2) 合并为单文件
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

{attribute 'qualified_only'}
{attribute 'strict'}
{attribute 'conditionalshow'}
{attribute 'to_string'}
TYPE E_Scope :
(
	eLog			:= 0,
	eLogger			:= 1,
	eScoped			:= 2,
	eTask			:= 3
) BYTE;
END_TYPE

FUNCTION INTERNAL F_LogTArg
VAR_INPUT
	eLogLevel		: E_LogLevel;
	sLogger			: Tc2_Utilities.T_MaxString;
	sMessage		: Tc2_Utilities.T_MaxString;
	stArg1			: Tc2_Utilities.T_Arg;
	stArg2			: Tc2_Utilities.T_Arg;
	stArg3			: Tc2_Utilities.T_Arg;
	stArg4			: Tc2_Utilities.T_Arg;
	stArg5			: Tc2_Utilities.T_Arg;
	stArg6			: Tc2_Utilities.T_Arg;
	stArg7			: Tc2_Utilities.T_Arg;
	stArg8			: Tc2_Utilities.T_Arg;
	stArg9			: Tc2_Utilities.T_Arg;
	stArg10			: Tc2_Utilities.T_Arg;
	iContextBuilder	: I_ContextBuilder;
END_VAR
VAR
	fbLogEntry			: FB_LogEntry();
	pBuffer				: PVOID;
	nBufferCount		: UINT;	
	iLogEntryAdder		: I_LogEntryAdder;
	nIdx				: UINT;
	refScopedContext	: REFERENCE TO ST_ScopedContextStack;
END_VAR
fbLogEntry.Start(
	pLogger			:= ADR(sLogger),
	pMessage		:= ADR(sMessage),
	eLogLevel		:= eLogLevel,
	nTimeStampPlc	:= 0,
	nTimeStampClock	:= 0
);

IF stArg1.eType <> Tc2_Utilities.E_ArgType.ARGTYPE_UNKNOWN AND stArg1.pData <> 0 THEN
	fbLogEntry.AddTArg(1, stArg1);
END_IF

IF stArg2.eType <> Tc2_Utilities.E_ArgType.ARGTYPE_UNKNOWN AND stArg2.pData <> 0 THEN
	fbLogEntry.AddTArg(2, stArg2);
END_IF

IF stArg3.eType <> Tc2_Utilities.E_ArgType.ARGTYPE_UNKNOWN AND stArg3.pData <> 0 THEN
	fbLogEntry.AddTArg(3, stArg3);
END_IF

IF stArg4.eType <> Tc2_Utilities.E_ArgType.ARGTYPE_UNKNOWN AND stArg4.pData <> 0 THEN
	fbLogEntry.AddTArg(4, stArg4);
END_IF

IF stArg5.eType <> Tc2_Utilities.E_ArgType.ARGTYPE_UNKNOWN AND stArg5.pData <> 0 THEN
	fbLogEntry.AddTArg(5, stArg5);
END_IF

IF stArg6.eType <> Tc2_Utilities.E_ArgType.ARGTYPE_UNKNOWN AND stArg6.pData <> 0 THEN
	fbLogEntry.AddTArg(6, stArg6);
END_IF

IF stArg7.eType <> Tc2_Utilities.E_ArgType.ARGTYPE_UNKNOWN AND stArg7.pData <> 0 THEN
	fbLogEntry.AddTArg(7, stArg7);
END_IF

IF stArg8.eType <> Tc2_Utilities.E_ArgType.ARGTYPE_UNKNOWN AND stArg8.pData <> 0 THEN
	fbLogEntry.AddTArg(8, stArg8);
END_IF

IF stArg9.eType <> Tc2_Utilities.E_ArgType.ARGTYPE_UNKNOWN AND stArg9.pData <> 0 THEN
	fbLogEntry.AddTArg(9, stArg9);
END_IF

IF stArg10.eType <> Tc2_Utilities.E_ArgType.ARGTYPE_UNKNOWN AND stArg10.pData <> 0 THEN
	fbLogEntry.AddTArg(10, stArg10);
END_IF

IF __QUERYINTERFACE(PRG_TaskLog.TaskLogger.TaskContext, iLogEntryAdder) THEN
	iLogEntryAdder.AddToLogEntry(E_Scope.eTask, fbLogEntry);
END_IF

refScopedContext REF= PRG_ScopedContextStack.TaskContextStack;
FOR nIdx := 0 TO refScopedContext.nScopeContextCount - 1 DO
	IF __QUERYINTERFACE(refScopedContext.aScopedContext[nIdx], iLogEntryAdder) THEN
		iLogEntryAdder.AddToLogEntry(E_Scope.eScoped, fbLogEntry);
	END_IF
END_FOR

IF iContextBuilder <> 0 AND __QUERYINTERFACE(iContextBuilder, iLogEntryAdder) THEN
	iLogEntryAdder.AddToLogEntry(E_Scope.eLogger, fbLogEntry);
END_IF

fbLogEntry.End();

END_FUNCTION
