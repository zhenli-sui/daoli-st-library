(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCHKREAL
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU CHK_REAL ｜ License MIT
 *                         来源文件：oscatBasic/CHK_REAL.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CHK_REAL
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=217*)
    pt ACCESS ADR(X);				(* move real to dword, real_to_dword does not work becasze it treats dword as a number on many systems *)
    tmp := ROL(pt,1);			(* rotate left foir easy checking, sign will be at lease significant digit *)
    IF DWORD_TO_UDINT(tmp) < 16#FF000000 THEN
    	CHK_REAL := 16#00;		(* normalized and denormalized numbers *)
    ELSIF tmp = 16#FF000000 THEN
    	CHK_REAL := 16#20;		(* X is +infinity see IEEE754 *)
    ELSIF tmp = 16#FF000001 THEN
    	CHK_REAL := 16#40;		(* X is -infinity see IEEE754 *)
    ELSE
    	CHK_REAL := 16#80;		(* X is NAN see IEEE754 *)
    END_IF


    (* revision history
    hm	 20. jan. 2011	rev 1.0
    	original version

    *)

END_FUNCTION
