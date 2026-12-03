(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AxcELEMENTCOUNT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU ELEMENT_COUNT ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_network/POUs/OTHER/ELEMENT_COUNT.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] SEP                : BYTE ｜ 原文无注
// [INOUT] ELEMENT            : STRING(ELEMENT_LENGTH) ｜ 原文无注
// [RET  ] <return>           : INT
// 依据 / source: 上游文档 https://github.com/RWTH-EBC/AixOCAT（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := ELEMENT_COUNT(SEP := 16#01, ELEMENT := 'text');
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION ELEMENT_COUNT : INT
VAR_INPUT
	SEP : BYTE;
END_VAR
VAR_IN_OUT
	ELEMENT : STRING(ELEMENT_LENGTH);
END_VAR
VAR
	pt : POINTER TO ARRAY[1..ELEMENT_LENGTH] OF BYTE;
	l: INT;
	pos: INT;
END_VAR

(*
version 1.0	05. apr. 2011
programmer 	hugo
tested by		oscat

ELEMENT_COUNT liefert die anzahl der elemente einer liste.
die liste liegt als string von elementen vor die mit den zeichen SEP separiert sind.

*)
IF ELEMENT = '' THEN
	ELEMENT_COUNT := 0;
ELSE
	PT := ADR(ELEMENT);
	ELEMENT_COUNT := 1;
	l := LEN(ELEMENT);
	FOR pos := 1 TO l DO
		IF pt^[pos] = SEP THEN ELEMENT_COUNT := ELEMENT_COUNT + 1; END_IF;
	END_FOR;
END_IF;

(* revision histroy
ks	5. apr. 2011	rev 1.0
	original release

*)	
END_FUNCTION
