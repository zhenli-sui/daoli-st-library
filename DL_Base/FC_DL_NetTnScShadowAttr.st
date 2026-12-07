(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NetTnScShadowAttr
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatNetw.TN_SC_SHADOW_ATTR ｜ 原 POU TN_SC_SHADOW_ATTR ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_NetTnScShadowAttr : BYTE (* Telnet vision *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=191 *)
    VAR_INPUT 
        IBY_ATTR : BYTE;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=191*)
    (* Background Farbe auf Schwarz ändern      *)
    (* und dunkle Fordergrundfarben einschalten *)  
    FC_DL_NetTnScShadowAttr := ((IBY_ATTR AND BYTE#2#11110000) OR BYTE#2#00001000);

    (* revision history
    ks	10. mai. 2010	rev 1.0
    	original version
    *)
END_FUNCTION
