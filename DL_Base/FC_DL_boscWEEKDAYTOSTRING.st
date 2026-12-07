(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscWEEKDAYTOSTRING
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU WEEKDAY_TO_STRING ｜ License MIT
 *                         来源文件：oscatBasic/WEEKDAY_TO_STRING.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION WEEKDAY_TO_STRING
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=182*)
    IF LANG = 0 THEN ly := cLANGUAGE_DEFAULT; ELSE ly := MIN(LANG, cLANGUAGE_LMAX); END_IF
    IF WDAY < 1 OR WDAY > 7 THEN
    	RETURN;
    ELSIF LX = 0 THEN
    	RETVAL := cWEEKDAYS[ly, WDAY];
    ELSIF LX = 2 THEN
    	RETVAL := cWEEKDAYS2[ly, WDAY];
    END_IF
    WEEKDAY_TO_STRING := TRUE;

    (* revisison history

    hm	21. sep. 2008	rev 1.0
    	original version

    hm	19. oct. 2008	rev 1.1
    	changed language setup constants
    *)

END_FUNCTION
