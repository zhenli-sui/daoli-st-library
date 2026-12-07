(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscFSTRINGTODT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU FSTRING_TO_DT ｜ License MIT
 *                         来源文件：oscatBasic/FSTRING_TO_DT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FSTRING_TO_DT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=161*)
    (* scan input string *)
    WHILE FMT <> '' DO
    	c := LEFT(FMT,1);
    	IF c = ignore THEN
    		(* skip ignore characters *)
    		FMT := DELETE(FMT,1,1);
    		SDT := DELETE(SDT,1,1);
    	ELSIF c = fchar THEN
    		(* format chracter found skip format char and read identifier *)
    		(* store format identifier in c and skip to next char in FMT *)
    		c := MID(FMT,1,2);
    		FMT := DELETE(FMT,2,1);
    		(* extract the substring until the end of SDT or to next char of FMT *)
    		IF FMT = '' THEN
    			tmp := SDT;
    		ELSE
    			(* serach for end of substring *)
    			end := FIND(SDT, LEFT(FMT,1))-1;
    			tmp := LEFT(SDT, end);
    			SDT := DELETE(SDT, end,1);
    		END_IF
    		(* extract information from substring *)
    		IF c = 'Y' THEN
    			dy := STRING_TO_INT(tmp);
    			IF dy < 100 THEN dy := dy + 2000; END_IF
    		ELSIF c = 'M' THEN
    			dm := STRING_TO_INT(tmp);
    		ELSIF c = 'N' THEN
    			dm := FSTRING_TO_MONTH(tmp,0);
    		ELSIF c = 'D' THEN
    			dd := STRING_TO_INT(tmp);
    		ELSIF c = 'h' THEN
    			th := STRING_TO_INT(tmp);
    		ELSIF c = 'm' THEN
    			tm := STRING_TO_INT(tmp);
    		ELSIF c = 's' THEN
    			ts := STRING_TO_INT(tmp);
    		END_IF
    	ELSIF c = LEFT(SDT,1) THEN
    		(* skip matching characters *)
    		FMT := DELETE(FMT,1,1);
    		SDT := DELETE(SDT,1,1);
    	ELSE
    		RETURN;
    	END_IF
    END_WHILE

    FSTRING_TO_DT := SET_DT(dy,dm,dd,th,tm,ts);


    (* revision histroy
    hm	24. sep. 2008	rev 1.0
    	original release


    *)

END_FUNCTION
