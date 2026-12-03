(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscManual4
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU MANUAL_4 ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：INC）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscInc : INT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=55 *)
	VAR_INPUT
		X : INT;
		D : INT;
		M : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=55*)
    FC_DL_OscInc := (X + D + M + 1) MOD (M + 1);

    (* revision history
    hm	7. feb 2007		REV 1.0
    	original version

    hm	15. jan 2008	rev 1.1
    	allow for neagtive increment

    *)
END_FUNCTION

FUNCTION_BLOCK FB_DL_OscManual4 (* Automation *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=465 *)
	VAR_INPUT
		I0 : BOOL;
		I1 : BOOL;
		I2 : BOOL;
		I3 : BOOL;
		MAN : BOOL;
		STP : BOOL;
		M0 : BOOL;
		M1 : BOOL;
		M2 : BOOL;
		M3 : BOOL;
	END_VAR
	VAR_OUTPUT
		Q0 : BOOL;
		Q1 : BOOL;
		Q2 : BOOL;
		Q3 : BOOL;
		STATUS : BYTE;
	END_VAR
	VAR
		edge_ : BOOL;
		pos : INT;
		tog : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=465*)
    IF MAN THEN
    	IF NOT tog THEN
    		Q0 := M0;
    		Q1 := M1;
    		Q2 := M2;
    		Q3 := M3;
    		STATUS := 101;
    	END_IF
    	IF STP AND NOT edge_ THEN
    		tog := TRUE;
    		CASE pos OF
    			0:	Q0 := TRUE;
    				Q1 := FALSE;
    				Q2 := FALSE;
    				Q3 := FALSE;
    				STATUS := 110;
    			1:	Q0 := FALSE;
    				Q1 := TRUE;
    				Q2 := FALSE;
    				Q3 := FALSE;
    				STATUS := 111;
    			2:	Q0 := FALSE;
    				Q1 := FALSE;
    				Q2 := TRUE;
    				Q3 := FALSE;
    				STATUS := 112;
    			3:	Q0 := FALSE;
    				Q1 := FALSE;
    				Q2 := FALSE;
    				Q3 := TRUE;
    				STATUS := 113;
    		END_CASE
    		pos := FC_DL_OscInc(pos,1,3);
    	END_IF
    ELSE
    	Q0 := I0;
    	Q1 := I1;
    	Q2 := I2;
    	Q3 := I3;
    	STATUS := 100;
    	tog := FALSE;
    	pos := 0;
    END_IF

    (* remember STATUS of STP *)
    edge_ := STP;



    (* revision history
    hm	17. jun 2008		rev 1.0
    	original version

    *)
END_FUNCTION_BLOCK
