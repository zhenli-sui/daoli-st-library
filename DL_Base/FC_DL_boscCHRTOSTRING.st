(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscCHRTOSTRING
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU CHR_TO_STRING ｜ License MIT
 *                         来源文件：oscatBasic/CHR_TO_STRING.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CHR_TO_STRING
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=148*)
    PT ACCESS ADR(RETVAL); //Assign the return value address to pointer
    PT := C; // set the pointers value to C
    PT ACCESS (ADR(PT) + 1); //increment the pointers value by one to get the next byte of the return string. STRING[1] is two bytes long
    PT := 0; //Set the pointer value to 0
    CHR_TO_STRING := TRUE;

    (* revision history
    hm	16 jan 2007		rev 1.0
    	original version

    hm	4. feb. 2008	rev 1.1
    	return string would not be terminated properly

    hm	29. mar. 2008	rev 1.2
    	changed STRING to STRING(1)

    hm	17. dec. 2008	rev 1.3
    	changed name of function from chr to CHR_TO_STRING
    *)

END_FUNCTION
