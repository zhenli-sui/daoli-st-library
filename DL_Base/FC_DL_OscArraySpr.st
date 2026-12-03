(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscArraySpr
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.ARRAY_SPR ｜ 原 POU ARRAY_SPR ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] PT                 : REFERENCE TO ARRAY[0..32000] OF REAL ｜ 原文无注
// [IN   ] SIZE               : UINT ｜ 原文无注
// [RET  ] <return>           : REAL
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_OscArraySpr(PT := aRef, SIZE := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_OscArraySpr : REAL (* Array *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=79 *)
	VAR_INPUT
		PT : REFERENCE TO ARRAY[0..32000] OF REAL;
		SIZE : UINT;
	END_VAR
	VAR
		i : UDINT;
		stop : UDINT;
		FC_DL_OscArrayMax : REAL;
		FC_DL_OscArrayMin : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=79*)
    stop := (SIZE -SIZEOF(PT)) / SIZEOF(PT);
    FC_DL_OscArrayMin := PT[0];
    FC_DL_OscArrayMax := PT[0];
    FOR i := 1 TO stop DO
    	IF PT[i] > FC_DL_OscArrayMax THEN FC_DL_OscArrayMax := PT[i];
    	ELSIF PT[i] < FC_DL_OscArrayMin THEN FC_DL_OscArrayMin := PT[i];
    	END_IF
    END_FOR
    FC_DL_OscArraySpr := FC_DL_OscArrayMax - FC_DL_OscArrayMin;


    (* revision history
    hm 	2. oct. 2006	rev 1.0
    	original version

    hm	16. mar. 2008	rev 1.1
    	changed type of input SIZE to uint

    *)
END_FUNCTION
