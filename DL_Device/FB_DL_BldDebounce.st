(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BldDebounce
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBuild.DEBOUNCE ｜ 原 POU DEBOUNCE ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_DL_BldDebounce (* Electrical *)(* http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=49 *)
    VAR_INPUT 
        IN : BOOL;
        TD : TIME;
        PM : BOOL;
    END_VAR
    VAR_OUTPUT 
        Q : BOOL;
    END_VAR
    VAR 
        deb : TOF;
    END_VAR
    (*http://www.oscat.de/images/OSCATBuilding/oscat_building100_en.pdf#page=49*)
    
    IF NOT deb.Q AND IN THEN
    	(* rising edge on input detetced a *)
    	Q := TRUE;
    ELSIF NOT PM THEN
    	Q := deb.Q;
    ELSE
    	Q := FALSE;
    END_IF

    (* run FB_DL_BldDebounce timer *)
    deb(IN := IN, PT := TD);



    (*
    hm 22. sep. 2008	rev 1.0
    	original version

    *)
END_FUNCTION_BLOCK
