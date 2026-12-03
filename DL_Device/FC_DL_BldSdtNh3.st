(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BldSdtNh3
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBuild.SDT_NH3 ｜ 原 POU SDT_NH3 ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_BldSdtNh3 : REAL (* HLK *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=446 *)
    VAR_INPUT 
        P : REAL;
    END_VAR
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


    IF P < 1.0E-3 THEN
    	FC_DL_BldSdtNh3 := -110.0;
    ELSIF P < 1.0 THEN
    	FC_DL_BldSdtNh3 := 506.713 / (3.18757 - LOG(P)) - 192.37 ;
    ELSE
    	FC_DL_BldSdtNh3 := 1113.928 / (4.86886 - LOG(P)) - 262.71 ;
    END_IF



    (* revision history

    hm 20 aug 2009		rev 1.0
    	original version

    *)
END_FUNCTION
