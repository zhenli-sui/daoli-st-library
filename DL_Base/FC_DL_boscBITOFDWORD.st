(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscBITOFDWORD
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU BIT_OF_DWORD ｜ License MIT
 *                         来源文件：oscatBasic/BIT_OF_DWORD.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION BIT_OF_DWORD
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=213*)
    BIT_OF_DWORD := (SHR(IN,N) AND 16#00000001) > 0;


    (* old code used before rev 1.1
    temp := SHR(IN,N);
    BIT_OF_DWORD := temp.0;
    *)


    (* revision history
    hm	4. aug. 2006	rev 1.0
    	original version

    hm	29. feb 2008	rev 1.1
    	improved performance

    hm	6. jun. 2008	rev 1.2
    	changes type of input N from byte to int
    *)

END_FUNCTION
