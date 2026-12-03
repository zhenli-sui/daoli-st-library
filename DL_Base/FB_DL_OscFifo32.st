(*==============================================================================
 * 组件名称 (Component)  : FB_DL_OscFifo32
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU FIFO_32 ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：INC1）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscInc1 : INT (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=56 *)
	VAR_INPUT
		X : INT;
		N : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=56*)
    IF X >= N - 1 THEN
    	FC_DL_OscInc1 := 0;
    ELSE
    	FC_DL_OscInc1 := X + 1;
    END_IF



    (* revision history
    hm	13. oct. 2008	rev 1.0
    	original version

    hm	22. oct. 2008	rev 1.1
    	added statement to return value for compatibility reasons

    hm	23. feb. 2009	rev 1.2
     	when FC_DL_OscInc1 is called with X >= N FC_DL_OscInc will continue with 0
    *)
END_FUNCTION

FUNCTION_BLOCK FB_DL_OscFifo32 (* Memory *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=184 *)
	VAR_INPUT
		DIN : DWORD;
		E : BOOL := TRUE;
		RD : BOOL;
		WD : BOOL;
		RST : BOOL;
	END_VAR
	VAR_OUTPUT
		DOUT : DWORD;
		EMPTY : BOOL := TRUE;
		FULL : BOOL;
	END_VAR
	VAR
		fifo : ARRAY[0..n] OF DWORD;
		pr : INT;
		pw : INT;
	END_VAR
	VAR CONSTANT
		n : INT := 32; (* changing this value will chage the number of stored elements in the fifo *)
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=184*)
    IF RST THEN
    	pw := pr;
    	FULL := FALSE;
    	EMPTY := TRUE;
    	DOUT := 0;
    ELSIF E THEN
    	IF NOT EMPTY AND RD THEN
    		DOUT := fifo[pr];
    		pr := FC_DL_OscInc1(pr,n);
    		EMPTY := pr = pw;
    		FULL := FALSE;
    	END_IF
    	IF NOT FULL AND WD THEN
    		fifo[pw] := DIN;
    		pw := FC_DL_OscInc1(pw,n);
    		FULL := pw = pr;
    		EMPTY := FALSE;
    	END_IF
    END_IF

    (* revision history
    hm	4. aug. 2006	rev 1.0
    	original version

    hm	19. feb 2008	rev 1.1
    	performance improvements

    hm	17. oct. 2008	rev 1.2
    	improved performance

    ks	27. oct. 2008 rev 1.3
    	improved FC_DL_OscCode

    hm	14. mar. 2009	rev 1.4
    	removed double assignments

    hm 24. jul. 2009	rev 2.0
    	chaged inputs E and WR to E, WD and WR
    	allow read and write in one cycle

    *)


END_FUNCTION_BLOCK
