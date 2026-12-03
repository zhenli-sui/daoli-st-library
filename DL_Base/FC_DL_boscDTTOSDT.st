(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscDTTOSDT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU DT_TO_SDT ｜ License MIT
 *                         来源文件：oscatBasic/DT_TO_SDT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION DT_TO_SDT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=122*)
    tmp := DT_TO_DATE(DTI);
    tdt := DT_TO_UDINT(DTI) - DATE_TO_UDINT(tmp);
    RETVAL.YEAR := YEAR_OF_DATE(tmp);
    RETVAL.MONTH := MONTH_OF_DATE(tmp);
    RETVAL.DAY := DAY_OF_MONTH(tmp);
    RETVAL.WEEKDAY := DAY_OF_WEEK(tmp);
    RETVAL.SECOND := UDINT_TO_INT(tdt MOD 60);
    RETVAL.MINUTE := UDINT_TO_INT((tdt / 60) MOD 60);
    RETVAL.HOUR := UDINT_TO_INT(tdt / 3600);
    DT_TO_SDT:=TRUE;
    (* revision history

    hm 18. oct. 2008	rev 1.0
    	original version

    *)

END_FUNCTION
