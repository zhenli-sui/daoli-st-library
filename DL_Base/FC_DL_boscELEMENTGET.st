(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscELEMENTGET
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU ELEMENT_GET ｜ License MIT
 *                         来源文件：oscatNetw/ELEMENT_GET.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION ELEMENT_GET
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=34*)
    (* load pointers *)
    pt := ADR(ELEMENT);
    po := ADR(ELEMENT_GET);

    (* search for the n-th occurence of a separation character and store position in i *)
    WHILE (cnt < POS) AND (i < ELEMENT_LENGTH) AND (pt[i] > 0) DO
    	IF pt[i] = SEP THEN cnt := cnt + 1; END_IF
    	i := i + 1;
    END_WHILE

    (* copy the list ELEMENT to output *)
    IF i < ELEMENT_LENGTH THEN c := pt[i]; END_IF
    WHILE (c <> SEP) AND (c > 0) AND (o < ELEMENT_LENGTH) AND (i < ELEMENT_LENGTH) DO
    	po[o] :=pt[i];
    	o := o + 1;
    	i := i + 1;
    	c := pt[i];
    END_WHILE

    (* terminate the output string *)
    po[o] := 0;

    (* revision histroy
    ks 05. apr. 2011	rev 1.0
    	original release

    *)

END_FUNCTION
