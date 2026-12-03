(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBINTODWORD
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BIN_TO_DWORD ｜ License MIT
 *                         来源文件：oscatBasic/BIN_TO_DWORD.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BIN_TO_DWORD
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=145*)
    pt ACCESS ADR(BIN);
    stop := LEN(BIN);
    FOR i := 1 TO stop DO
    	X := pt;
    	(* calculate the value of the digit *)
    	IF X = BYTE#48 THEN
    		BIN_TO_DWORD := SHL(BIN_TO_DWORD,1);
    	ELSIF X = BYTE#49 THEN
    		BIN_TO_DWORD := SHL(BIN_TO_DWORD,1) OR 1;
    	END_IF
    	pt ACCESS (ADR(pt) + 1);
    END_FOR



    (* revision histroy
    hm	18. jun. 2008	rev 1.0
    	original release

    hm	20. sep. 2008	rev 1.1
    	changed length of input dtring from 20 to 40

    hm	26. jul 2009	rev 1.2
    	optimized code
    *)

END_FUNCTION
