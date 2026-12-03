(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscMIRROR
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU MIRROR ｜ License MIT
 *                         来源文件：oscatBasic/MIRROR.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION MIRROR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=174*)
    pi ACCESS ADR(STR);
    po ACCESS ADR(RETVAL);
    lx := LEN(STR);
    FOR i := lx TO 1 BY - 1 DO
    	po := pi[i];
    	po ACCESS (ADR(po) + 1);
    END_FOR
    (* close output string *)
    po:= 0;
    MIRROR := TRUE;

    (* revision histroy
    hm	4. feb. 2008	rev 1.0
    	original release

    hm	29. mar. 2008	rev 1.1
    	changed STRING to STRING(STRING_LENGTH)
    *)

END_FUNCTION
