(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscTIMECHECK
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU TIMECHECK ｜ License MIT
 *                         来源文件：oscatBasic/TIMECHECK.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TIMECHECK
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=141*)
    IF STOP < START THEN
    	TIMECHECK := START <= TD OR TD < STOP;
    ELSE
    	TIMECHECK := START <= TD AND TD < STOP;
    END_IF



    (* revision history
    hm 19. jul. 2009	rev 1.0
    	original release

    *)

END_FUNCTION
