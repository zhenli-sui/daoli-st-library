(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BldSwReconfig
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBuild.SW_RECONFIG ｜ 原 POU SW_RECONFIG ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_BldSwReconfig (* Electrical *)(* http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=57 *)
    VAR_INPUT 
        IN : BOOL;
        TD : TIME;
        TR : TIME;
    END_VAR
    VAR_OUTPUT 
        Q : BOOL;
    END_VAR
    VAR 
        T1 : TON;
        T2 : TON;
        INV : BOOL;
    END_VAR
    (*http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=57*)
    (* run FB_DL_BldDebounce circuit *)
    T1(IN := IN, PT := TD);

    IF TR > t#0s THEN
    	(* generate output *)
    	Q := T1.Q XOR INV;
    	(* reconfiguration timer *)
    	T2(IN := Q, pt := TR);
    	(* when T2.Q goes high then reverse INV *)
    	IF T2.Q THEN INV := NOT INV; END_IF
    ELSE
    	Q := T1.Q;
    END_IF



    (* revision history
    hm	22.10.2008	rev 1.0
    	original version

    *)

END_FUNCTION_BLOCK
