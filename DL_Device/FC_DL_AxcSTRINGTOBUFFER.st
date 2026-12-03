(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AxcSTRINGTOBUFFER
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU _STRING_TO_BUFFER ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_basic/POUs/Buffer Management/_STRING_TO_BUFFER.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] STR                : STRING(STRING_LENGTH) ｜ 原文无注
// [IN   ] POS                : INT ｜ 原文无注
// [IN   ] PT                 : POINTER TO ARRAY[0..32767] OF BYTE ｜ 原文无注
// [IN   ] SIZE               : UINT ｜ 原文无注
// [RET  ] <return>           : INT
// 依据 / source: 上游文档 https://github.com/RWTH-EBC/AixOCAT（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := _STRING_TO_BUFFER(STR := 'text', POS := 1, PT := aRef, SIZE := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION _STRING_TO_BUFFER : INT
VAR_INPUT
	STR : STRING(STRING_LENGTH);
	POS : INT;
	PT : POINTER TO ARRAY[0..32767] OF BYTE;
	SIZE : UINT;
END_VAR
VAR
	ps : POINTER TO BYTE;
	i: INT;
	end: INT;
END_VAR


(*
version 1.4	2. jan. 2012
programmer 	hugo
tested by		oscat

this function will copy a string into an array of byte starting at position pos.
the function needs to be called:	_String_To_buffer(str, pos, adr("array"),sizeof("array"));
this function will manipulate the array directly in memory and returns the position after the input string when finished.
because this function works with pointers its very time efficient and it needs no extra memory.

*)
ps := ADR(str);
end := MIN(pos + LEN(str), UINT_TO_INT(size));
IF end > 0 THEN end := end -1; END_IF;
FOR i := pos TO end DO
	pt^[i] := ps^;
	ps := ps + 1;
END_FOR;

_STRING_TO_BUFFER := i;

(* revision History

hm 	5. mar. 2008	rev 1.0
	original version

hm	16. mar. 2008	rev 1.1
	changed type of input size to uint

hm	13. may. 2008	rev 1.2
	changed type of pointer to array[1..32767]
	changed size of string to STRING_LENGTH

hm	12. nov. 2009	rev 1.3
	limit end to size - 1

hm	2. jan 2012	rev 1.4
	return the position after the input string when finished
*)
END_FUNCTION
