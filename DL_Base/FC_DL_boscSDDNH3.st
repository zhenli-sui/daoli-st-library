(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscSDDNH3
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU SDD_NH3 ｜ License MIT
 *                         来源文件：oscatBuild/SDD_NH3.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SDD_NH3
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=446*)
    (*
    calculate according to NIST
    Antoine Equation Parameters
    log10(P) = A - (B / (T + C))
    	P = vapor pressure (bar)
    	T = temperature (K)
    Temperature (K)	A	B	C	Reference	Comment

     T = 164.0 - 239.5, A =	3.18757, B =506.713, C=-80.78	Stull, 1947	Coefficents calculated by NIST from author's data.
     T = 239.5 - 371.4, A =	4.86886, B = 1113.928, C = -10.409	Stull, 1947	Coefficents calculated by NIST from author's data.
    *)



    IF T < -33.65 THEN
    	SDD_NH3 := EXP(7.3396511649 - ( 1166.7498002 / ( T + 192.37 )));
    ELSE
    	SDD_NH3 := EXP(11.210964456 - ( 2564.9140075 / ( T + 262.741 )));
    END_IF



    (* revision history

    hm 19 aug 2009		rev 1.0
    	original version

    *)

END_FUNCTION
