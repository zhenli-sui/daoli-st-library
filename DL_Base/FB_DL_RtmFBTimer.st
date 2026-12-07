(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RTMFBTimer
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/fisothemes/TwinCAT-Retentive-Timers ｜ 原 POU FB_Timer ｜ License MIT
 *                         来源文件：Retentive Timers/RetentiveTimers/POUs/Function Blocks/FB_Timer.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-RTM
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// Pausable Timer Function Block
FUNCTION_BLOCK FB_Timer
VAR_INPUT
    bStart 		: BOOL; // Start (TRUE) or Stop (FALSE) Timer 
	bPause 		: BOOL; // Pause Timer (TRUE), Only Pauses if IN := TRUE
    tSet		: TIME; // Set Time
END_VAR
VAR_OUTPUT
    bElapsed 	: BOOL;	// Becomes TRUE after Set Time has passed
    tElapsed 	: TIME; // Time Elapsed
END_VAR
VAR
	fbTON 		: TON;
	tPaused 	: TIME;
	eState		: (START, PAUSE);
END_VAR
IF NOT(bStart) THEN tPaused := tElapsed := T#0MS; END_IF
fbTON(PT := tSet - tPaused, Q => bElapsed);
IF bPause THEN 
	tPaused := fbTON.ET + tPaused; 
	fbTON(IN := FALSE); 
ELSE 
	fbTON(IN := bStart); 
	tElapsed := fbTON.ET + tPaused; 
	END_IF
END_FUNCTION_BLOCK
