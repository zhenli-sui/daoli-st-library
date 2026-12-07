(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscMID3
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU MID3 ｜ License MIT
 *                         来源文件：oscatBasic/MID3.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION MID3
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=59*)
    IF IN1 > IN2 THEN MID3 := IN1; IN1 := IN2; IN2 := MID3; END_IF
    IF IN2 > IN3 THEN IN2 := IN3; END_IF
    MID3 := SEL(IN1 > IN2, IN2, IN1);


    (*
    hm	1.1.2007	rev 1.1
    	rewrote the function for better performance

    hm	18. mar. 2011	rev 1.2
    	improve performance
    *)

END_FUNCTION
