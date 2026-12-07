(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTOUML
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TO_UML ｜ License MIT
 *                         来源文件：oscatBasic/TO_UML.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TO_UML
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=180*)
    CASE BYTE_TO_USINT(IN) OF
    	196:	(* Ä *)
    		RETVAL := 'Ae';
    	214:	(* Ö *)
    		RETVAL := 'Oe';
    	220:	(* Ü *)
    		RETVAL := 'Ue';
    	223:	(* ß *)
    		RETVAL := 'ss';
    	228:	(* ä *)
    		RETVAL := 'ae';
    	246:	(* ö *)
    		RETVAL := 'oe';
    	252:	(* ü *)
    		RETVAL := 'ue';
    ELSE
    	CHR_TO_STRING(IN, RETVAL);
    END_CASE
    TO_UML := TRUE;


    (* revision history
    hm	29. mar. 2008	rev 1.0
    	original version

    hm	17. dec. 2008	rev 1.1
    	changes name of function chr to chr_to_string

    *)

END_FUNCTION
