(*==============================================================================
 * 组件名称 (Component)  : FC_DL_l4tcFLogA
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/mbc-engineering/log4TC ｜ 原 POU F_LogA ｜ License Apache-2.0
 *                         来源文件：source/TwinCat_Lib/log4tc/log4tc/mbc_Log4TC/POUs/F_LogA.TcPOU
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

FUNCTION INTERNAL F_LogA 
VAR_INPUT
	eLogLevel		: E_LogLevel;
	sLogger			: T_MaxString;
	sMessage		: T_MaxString;
	nArgCount		: UINT (0..10);
	aArg1			: ANY;
	aArg2			: ANY;
	aArg3			: ANY;
	aArg4			: ANY;
	aArg5			: ANY;
	aArg6			: ANY;
	aArg7			: ANY;
	aArg8			: ANY;
	aArg9			: ANY;
	aArg10			: ANY;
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

IF nArgCount >= 1 THEN
	fbLogEntry.AddAnyArg(1, aArg1);
END_IF
IF nArgCount >= 2 THEN 
	fbLogEntry.AddAnyArg(2, aArg2);
END_IF
IF nArgCount >= 3 THEN 
	fbLogEntry.AddAnyArg(3, aArg3);
END_IF
IF nArgCount >= 4 THEN 
	fbLogEntry.AddAnyArg(4, aArg4);
END_IF
IF nArgCount >= 5 THEN 
	fbLogEntry.AddAnyArg(5, aArg5);
END_IF
IF nArgCount >= 6 THEN 
	fbLogEntry.AddAnyArg(6, aArg6);
END_IF
IF nArgCount >= 7 THEN 
	fbLogEntry.AddAnyArg(7, aArg7);
END_IF
IF nArgCount >= 8 THEN 
	fbLogEntry.AddAnyArg(8, aArg8);
END_IF
IF nArgCount >= 9 THEN 
	fbLogEntry.AddAnyArg(9, aArg9);
END_IF
IF nArgCount >= 10 THEN 
	fbLogEntry.AddAnyArg(10, aArg10);
END_IF

IF __QUERYINTERFACE(PRG_TaskLog.TaskLogger.TaskContext, iLogEntryAdder) THEN
	iLogEntryAdder.AddToLogEntry(E_Scope.eTask, fbLogEntry);
END_IF

refScopedContext REF= PRG_ScopedContextStack.TaskContextStack;
IF refScopedContext.nScopeContextCount > 0 THEN
	FOR nIdx := 0 TO refScopedContext.nScopeContextCount - 1 DO
		IF __QUERYINTERFACE(refScopedContext.aScopedContext[nIdx], iLogEntryAdder) THEN
			iLogEntryAdder.AddToLogEntry(E_Scope.eScoped, fbLogEntry);
		END_IF
	END_FOR
END_IF

IF iContextBuilder <> 0 AND __QUERYINTERFACE(iContextBuilder, iLogEntryAdder) THEN
	iLogEntryAdder.AddToLogEntry(E_Scope.eLogger, fbLogEntry);
END_IF

fbLogEntry.End();

END_FUNCTION
