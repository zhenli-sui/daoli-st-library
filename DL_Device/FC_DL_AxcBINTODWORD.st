(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AxcBINTODWORD
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU BIN_TO_DWORD ｜ License MIT
 *                         来源文件：OSCAT/OSCAT/OSCAT/oscat_basic/POUs/String/BIN_TO_DWORD.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] BIN                : STRING(40) ｜ 原文无注
// [RET  ] <return>           : DWORD
// 依据 / source: 上游文档 https://github.com/RWTH-EBC/AixOCAT（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := BIN_TO_DWORD(BIN := 'text');
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION BIN_TO_DWORD : DWORD
VAR_INPUT
	BIN : STRING(40);
END_VAR
VAR
	pt : POINTER TO BYTE;
	i: INT;
	X: BYTE;
	stop: INT;
END_VAR

(*
version 1.2	26. jul. 2009
programmer 	hugo
tested by		oscat

BINARY_TO_DWORD converts a binary string into a dword.

*)
pt := ADR(bin);
stop := LEN(bin);
FOR I := 1 TO stop DO
	x := pt^;
	(* calculate the value of the digit *)
	IF X = 48 THEN
		BIN_TO_DWORD := SHL(BIN_TO_DWORD,1);
	ELSIF X = 49 THEN
		BIN_TO_DWORD := SHL(BIN_TO_DWORD,1) OR 1;
	END_IF;
	pt := pt + 1;
END_FOR;



(* revision histroy
hm	18. jun. 2008	rev 1.0
	original release

hm	20. sep. 2008	rev 1.1
	changed length of input dtring from 20 to 40

hm	26. jul 2009	rev 1.2
	optimized code
*)	

END_FUNCTION
