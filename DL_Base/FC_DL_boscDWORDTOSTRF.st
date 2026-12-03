(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDWORDTOSTRF
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DWORD_TO_STRF ｜ License MIT
 *                         来源文件：oscatBasic/DWORD_TO_STRF.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DWORD_TO_STRF
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=154*)
    (* limit N to max 20 characters *)
    (* convert dword to string first and cut to length N *)
    temp := DWORD_TO_STRING(IN);
    FIX(temp,LIMIT(0,N,20),48,1, RETVAL);
    DWORD_TO_STRF := TRUE;

    (* revision history
    hm	26. jan.2007	rev 1.0		
    	original version

    hm	29. mar. 2008	rev 1.1
    	changed STRING to STRING(20)
    	limit the output string to max 20 digits
    *)

END_FUNCTION
