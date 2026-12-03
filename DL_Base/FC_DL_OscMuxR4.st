(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscMuxR4
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.MUX_R4 ｜ 原 POU MUX_R4 ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] IN0                : REAL ｜ 原文无注
// [IN   ] IN1                : REAL ｜ 原文无注
// [IN   ] IN2                : REAL ｜ 原文无注
// [IN   ] IN3                : REAL ｜ 原文无注
// [IN   ] A0                 : BOOL ｜ 原文无注
// [IN   ] A1                 : BOOL ｜ 原文无注
// [RET  ] <return>           : REAL
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_OscMuxR4(IN0 := 1.0, IN1 := 1.0, IN2 := 1.0, IN3 := 1.0, A0 := TRUE, A1 := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OscMuxR4 : REAL (* FB_DL_OscSignal processing *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=282 *)
	VAR_INPUT
		IN0 : REAL;
		IN1 : REAL;
		IN2 : REAL;
		IN3 : REAL;
		A0 : BOOL;
		A1 : BOOL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=282*)
    IF A1 THEN
    	FC_DL_OscMuxR4 := SEL(A0, IN2, IN3);
    ELSE
    	FC_DL_OscMuxR4 := SEL(A0, IN0, IN1);
    END_IF



    (* revision history
    hm	19. jan 2007	rev 1.0
    	original version

    hm	16. oct. 2008	rev 1.1
    	improved performance
    *)
END_FUNCTION
