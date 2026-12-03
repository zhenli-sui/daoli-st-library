(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BldWct
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBuild.WCT ｜ 原 POU WCT ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] T                  : REAL ｜ 原文无注
// [IN   ] V                  : REAL ｜ 原文无注
// [RET  ] <return>           : REAL
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_BldWct(T := 1.0, V := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BldWct : REAL (* HLK *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=453 *)
    VAR_INPUT 
        T : REAL;
        V : REAL;
    END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=453*)
    IF V < 5.0 OR T > 10.0 THEN
    	FC_DL_BldWct := T;
    ELSE
    	FC_DL_BldWct := 13.12 + 0.6215 * T +(0.3965 * T - 11.37) * EXP(LN(V) * 0.16);
    END_IF


    (* revision history
    hm	7 feb 2007		rev 1.0
    	original version

    hm	7 dec 2007	rev 1.1
    	changed code for better performance

    hm	13. mar. 2009	rev 1.2
    	real constants updated to new systax using dot

    *)
END_FUNCTION
