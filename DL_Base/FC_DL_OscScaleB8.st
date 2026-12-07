(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscScaleB8
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.SCALE_B8 ｜ 原 POU SCALE_B8 ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] IN1                : BYTE ｜ 原文无注
// [IN   ] IN2                : BYTE ｜ 原文无注
// [IN   ] IN3                : BYTE ｜ 原文无注
// [IN   ] IN4                : BYTE ｜ 原文无注
// [IN   ] IN5                : BYTE ｜ 原文无注
// [IN   ] IN6                : BYTE ｜ 原文无注
// [IN   ] IN7                : BYTE ｜ 原文无注
// [IN   ] IN8                : BYTE ｜ 原文无注
// [IN   ] K                  : REAL ｜ 原文无注
// [IN   ] O                  : REAL ｜ 原文无注
// [IN   ] IN1_MIN            : REAL ｜ 原文无注
// [IN   ] IN1_MAX            : REAL := 1000 ｜ 原文无注
// [IN   ] IN2_MIN            : REAL ｜ 原文无注
// [IN   ] IN2_MAX            : REAL := 1000 ｜ 原文无注
// [IN   ] IN3_MIN            : REAL ｜ 原文无注
// [IN   ] IN3_MAX            : REAL := 1000 ｜ 原文无注
// [IN   ] IN4_MIN            : REAL ｜ 原文无注
// [IN   ] IN4_MAX            : REAL := 1000 ｜ 原文无注
// [IN   ] IN5_MIN            : REAL ｜ 原文无注
// [IN   ] IN5_MAX            : REAL := 1000 ｜ 原文无注
// [IN   ] IN6_MIN            : REAL ｜ 原文无注
// [IN   ] IN6_MAX            : REAL := 1000 ｜ 原文无注
// [IN   ] IN7_MIN            : REAL ｜ 原文无注
// [IN   ] IN7_MAX            : REAL := 1000 ｜ 原文无注
// [IN   ] IN8_MIN            : REAL ｜ 原文无注
// [IN   ] IN8_MAX            : REAL := 1000 ｜ 原文无注
// [RET  ] <return>           : REAL
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_OscScaleB8(IN1 := 16#01, IN2 := 16#01, IN3 := 16#01, IN4 := 16#01, IN5 := 16#01, IN6 := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OscScaleB8 : REAL (* FB_DL_OscSignal processing *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=292 *)
	VAR_INPUT
		IN1 : BYTE;
		IN2 : BYTE;
		IN3 : BYTE;
		IN4 : BYTE;
		IN5 : BYTE;
		IN6 : BYTE;
		IN7 : BYTE;
		IN8 : BYTE;
		K : REAL;
		O : REAL;
		IN1_MIN : REAL;
		IN1_MAX : REAL := 1000;
		IN2_MIN : REAL;
		IN2_MAX : REAL := 1000;
		IN3_MIN : REAL;
		IN3_MAX : REAL := 1000;
		IN4_MIN : REAL;
		IN4_MAX : REAL := 1000;
		IN5_MIN : REAL;
		IN5_MAX : REAL := 1000;
		IN6_MIN : REAL;
		IN6_MAX : REAL := 1000;
		IN7_MIN : REAL;
		IN7_MAX : REAL := 1000;
		IN8_MIN : REAL;
		IN8_MAX : REAL := 1000;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=292*)
    FC_DL_OscScaleB8 := 	(((IN1_MAX - IN1_MIN)* BYTE_TO_USINT(IN1) + (IN2_MAX - IN2_MIN)* BYTE_TO_USINT(IN2) + (IN3_MAX - IN3_MIN)* BYTE_TO_USINT(IN3) + (IN4_MAX - IN4_MIN)* BYTE_TO_USINT(IN4) +
    				(IN5_MAX - IN5_MIN)* BYTE_TO_USINT(IN5) + (IN6_MAX - IN6_MIN)* BYTE_TO_USINT(IN6) + (IN7_MAX - IN7_MIN)* BYTE_TO_USINT(IN7) + (IN8_MAX - IN8_MIN)* BYTE_TO_USINT(IN8)) * 0.003921569
    				 + IN1_MIN + IN2_MIN + IN3_MIN + IN4_MIN + IN5_MIN + IN6_MIN + IN7_MIN + IN8_MIN) * K + O;


    (* revision History
    hm	19. jan.2007	rev 1.1
    	changed outputs to real to avoid overflow of integer
    	added FC_DL_OscOffset for better cascading of FC_DL_OscScale functions

    hm	6. jan. 2008	rev 1.2
    	improved performance

    hm	26. oct. 2008	rev 1.3
    	FC_DL_OscCode optimization

    hm	3. nov. 2008	rev 1.4
    	used wrong factor in formula

    *)
END_FUNCTION
