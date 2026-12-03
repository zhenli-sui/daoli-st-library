(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscFrmpB
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU FRMP_B ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] START              : BYTE ｜ 原文无注
// [IN   ] DIR                : BOOL ｜ 原文无注
// [IN   ] TD                 : TIME ｜ 原文无注
// [IN   ] TR                 : TIME ｜ 原文无注
// [RET  ] <return>           : BYTE
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_OscFrmpB(START := 16#01, DIR := TRUE, TD := T#100ms, TR := T#100ms);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OscFrmpB : BYTE (* Functions *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=98 *)
	VAR_INPUT
		START : BYTE;
		DIR : BOOL;
		TD : TIME;
		TR : TIME;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=98*)
    IF TD < TR THEN
    	FC_DL_OscFrmpB := USINT_TO_BYTE(MIN(UDINT_TO_USINT((TIME_TO_UDINT(TD) * 256) / TIME_TO_UDINT(TR)), SEL(DIR, BYTE_TO_USINT(START), 255 - BYTE_TO_USINT(START))));
    	IF DIR THEN
    		FC_DL_OscFrmpB := USINT_TO_BYTE(BYTE_TO_USINT(START) + BYTE_TO_USINT(FC_DL_OscFrmpB));
    	ELSE
    		FC_DL_OscFrmpB := USINT_TO_BYTE(BYTE_TO_USINT(START) - BYTE_TO_USINT(FC_DL_OscFrmpB));
    	END_IF
    ELSE
    	FC_DL_OscFrmpB := SEL(DIR, BYTE#0, BYTE#255);
    END_IF


    (* revision history

    17. feb. 2011	rev 1.0
    	new module

    *)
END_FUNCTION
