(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcTONP
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU TON_P ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_basic/POUs/Time&Date/TON_P.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK TON_P	// Ton pausable
(* If IN is FALSE, Q is FALSE and ET is 0. As soon as IN becomes TRUE, 
the time will begin to be counted in milliseconds in ET until its value is equal to PT. 
It will then remain constant. Q is TRUE when IN is TRUE and ET is equal to PT. 
Otherwise it is FALSE. Thus, Q has a rising edge when the time indicated in PT in milliseconds has run out. 
PAUSE allows for pausing the timer while retaining the elapsed time. 
The timer will thus continue with the same amount of time left before pausing. *)
VAR_INPUT
    IN : BOOL;		(* starts timer with rising edge, resets timer with falling edge *)
    PT : TIME;		(* time to pass, before Q is set *)
    PAUSE : BOOL;
END_VAR
VAR_OUTPUT
    Q : BOOL;		(* is TRUE, PT seconds after IN had a rising edge *)
    ET : TIME;		(* elapsed time *)
END_VAR
VAR
    rtPause : R_TRIG;	(* rising edge trigger *)
    tTimePaused : TIME;
    ton : TON;		(* timer on-delay *)
END_VAR
IF NOT IN THEN
    tTimePaused := T#0S;
END_IF

rtPause(CLK := IN AND PAUSE);

IF rtPause.Q THEN
    tTimePaused := tTimePaused + ton.ET;
END_IF

ton(IN := IN AND NOT PAUSE, PT := PT - tTimePaused);

//IF ET >= PT THEN
//	Q := TRUE;
//ELSE
//	Q := FALSE;
//END_IF

Q := ton.Q;

ET := tTimePaused + ton.ET;
END_FUNCTION_BLOCK
