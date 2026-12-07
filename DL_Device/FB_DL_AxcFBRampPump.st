(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcFBRampPump
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU FB_RampPump ｜ License MIT
 *                         来源文件：Examples/HeatPumpTestBenchControl/HeatPumpTestBenchControl/HeatPumpTestBenchControl/POUs/Write/FB_RampPump.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_RampPump
VAR_INPUT
	fStartVal	:	REAL;
	fEndVal		:	REAL;
	tDuration	:	TIME;
END_VAR
VAR_OUTPUT
	fCurVal		:	REAL;
	bActiveRamp	:	BOOL	:=	FALSE;
END_VAR
VAR
	Timer			:	TON;
	nDurMS			:	DWORD;	//duration in ms
	fInc			:	REAL;	//incremental change per ms
	nTimeAfterStart	:	DWORD;	//time after start of ramp in ms
END_VAR
IF NOT bActiveRamp THEN	//initialization
	nDurMS		:=	TIME_TO_DWORD(tDuration);
	fInc		:=	(fEndVal - fStartVal)/DWORD_TO_REAL(nDurMS);
	//reset timer
	Timer.IN	:=	FALSE;
	Timer();
	Timer.PT	:=	tDuration;
	bActiveRamp	:=	TRUE;
ELSE	//generate ramp
	Timer.IN		:=	TRUE;
	Timer();
	nTimeAfterStart	:=	TIME_TO_DWORD(Timer.ET);
	fCurVal			:=	fStartVal + fInc*DWORD_TO_REAL(nTimeAfterStart);
END_IF

IF Timer.Q THEN
	bActiveRamp	:=	FALSE;
END_IF
END_FUNCTION_BLOCK
