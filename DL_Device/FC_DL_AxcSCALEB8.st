(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AxcSCALEB8
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU SCALE_B8 ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_basic/POUs/Engineering/signal processing/SCALE_B8.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] in1                : BYTE ｜ 原文无注
// [IN   ] in2                : BYTE ｜ 原文无注
// [IN   ] in3                : BYTE ｜ 原文无注
// [IN   ] in4                : BYTE ｜ 原文无注
// [IN   ] in5                : BYTE ｜ 原文无注
// [IN   ] in6                : BYTE ｜ 原文无注
// [IN   ] in7                : BYTE ｜ 原文无注
// [IN   ] in8                : BYTE ｜ 原文无注
// [IN   ] K                  : REAL ｜ 原文无注
// [IN   ] O                  : REAL ｜ 原文无注
// [IN   ] in1_min            : REAL ｜ 原文无注
// [IN   ] in1_max            : REAL := 1000.0 ｜ 原文无注
// [IN   ] in2_min            : REAL ｜ 原文无注
// [IN   ] in2_max            : REAL := 1000.0 ｜ 原文无注
// [IN   ] in3_min            : REAL ｜ 原文无注
// [IN   ] in3_max            : REAL := 1000.0 ｜ 原文无注
// [IN   ] in4_min            : REAL ｜ 原文无注
// [IN   ] in4_max            : REAL := 1000.0 ｜ 原文无注
// [IN   ] in5_min            : REAL ｜ 原文无注
// [IN   ] in5_max            : REAL := 1000.0 ｜ 原文无注
// [IN   ] in6_min            : REAL ｜ 原文无注
// [IN   ] in6_max            : REAL := 1000.0 ｜ 原文无注
// [IN   ] in7_min            : REAL ｜ 原文无注
// [IN   ] in7_max            : REAL := 1000.0 ｜ 原文无注
// [IN   ] in8_min            : REAL ｜ 原文无注
// [IN   ] in8_max            : REAL := 1000.0 ｜ 原文无注
// [RET  ] <return>           : REAL
// 依据 / source: 上游文档 https://github.com/RWTH-EBC/AixOCAT（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := SCALE_B8(in1 := 16#01, in2 := 16#01, in3 := 16#01, in4 := 16#01, in5 := 16#01, in6 := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION SCALE_B8 : REAL
VAR_INPUT
	in1: BYTE;
	in2: BYTE;
	in3: BYTE;
	in4: BYTE;
	in5: BYTE;
	in6: BYTE;
	in7: BYTE;
	in8: BYTE;
	K : REAL;
	O : REAL;
END_VAR
VAR_INPUT CONSTANT
	in1_min: REAL;
	in1_max: REAL := 1000.0;
	in2_min: REAL;
	in2_max: REAL := 1000.0;
	in3_min: REAL;
	in3_max: REAL := 1000.0;
	in4_min: REAL;
	in4_max: REAL := 1000.0;
	in5_min: REAL;
	in5_max: REAL := 1000.0;
	in6_min: REAL;
	in6_max: REAL := 1000.0;
	in7_min: REAL;
	in7_max: REAL := 1000.0;
	in8_min: REAL;
	in8_max: REAL := 1000.0;
END_VAR

(*
version 1.4	3. nov. 2008
programmer 	hugo
tested by	oscat

this functiob block can scale up to 8 inputs.
the inputs have their min value at 0 and their max value at 255 while the min and max value can be either positive or negative.
the inputs ramp between min and max values for the respective inputs to be between (0..255).
the summed output is then scaled by an scale input K and a offset O can be added to the output.
the min and max input configurations can be edited in the cfc editor by double clicking the symbol body.

*)
SCALE_B8 := 	(((in1_max - in1_min)* in1 + (in2_max - in2_min)* in2 + (in3_max - in3_min)* in3 + (in4_max - in4_min)* in4 +
				(in5_max - in5_min)* in5 + (in6_max - in6_min)* in6 + (in7_max - in7_min)* in7 + (in8_max - in8_min)* in8) * 0.003921569
				 + in1_min + in2_min + in3_min + in4_min + in5_min + in6_min + in7_min + in8_min) * K + O;


(* revision History
hm	19. jan.2007	rev 1.1
	changed outputs to real to avoid overflow of integer
	added offset for better cascading of scale functions

hm	6. jan. 2008	rev 1.2
	improved performance

hm	26. oct. 2008	rev 1.3
	code optimization

hm	3. nov. 2008	rev 1.4
	used wrong factor in formula

*)
END_FUNCTION
