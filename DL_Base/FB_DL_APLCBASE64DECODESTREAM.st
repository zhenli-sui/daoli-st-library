(*==============================================================================
 * 组件名称 (Component)  : FB_DL_APLCBASE64DECODESTREAM
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU BASE64_DECODE_STREAM ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/BASE64_DECODE_STREAM.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] SIZE1              : INT ｜ 原文无注
// [INOUT] BUF1               : ARRAY[0..63] OF BYTE ｜ 原文无注
// [INOUT] BUF2               : ARRAY[0..47] OF BYTE ｜ 原文无注
// [OUT  ] SIZE2              : INT ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/cangkui/AutoPLC（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  BASE64_DECODE_STREAM(SIZE1 := 1, BUF1 := aRef, BUF2 := aRef);
//   输出 SIZE2 于调用后读取（不作实参）；aRef/stTmp/'text' 为占位实参，按现场变量类型替换
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK BASE64_DECODE_STREAM
VAR_IN_OUT
    BUF1 : ARRAY[0..63] OF BYTE;
    BUF2 : ARRAY[0..47] OF BYTE;
END_VAR

VAR_INPUT
    SIZE1 : INT;
END_VAR

VAR_OUTPUT
    SIZE2 : INT;
END_VAR

VAR
    a : INT;
    b : WORD;
    o : INT;
    off : INT;
    i1 : INT;
    i2 : INT;
    c : INT;
END_VAR
IF SIZE1 <= 0 THEN SIZE2 := 0; RETURN; END_IF;
c := SIZE1 - 1;
i2 := 0;
a := 0;
b := 0;
FOR i1 := 0 TO c DO
	o := BUF1[i1];
	IF o = 61  (* = *) THEN	EXIT;
	ELSIF o > 96 (* a-z *) THEN off := 71;
	ELSIF o > 64 (* A-Z *) THEN off := 65;
	ELSIF o > 47 (* 0-9 *) THEN off := -4;
	ELSIF o = 43 (* + *) THEN off := -19;
	ELSIF o = 47 (* / *) THEN off := -16;
	END_IF;
	b := SHL(b,6) OR INT_TO_BYTE(o - off);
	a := a + 6;
	IF a >= 8 THEN
		a := a - 8;
		BUF2[i2] := WORD_TO_BYTE(SHR(b,a));
		i2 := i2 + 1;
		b := b AND NOT SHL(WORD#16#FFFF,a);
	END_IF;
END_FOR;
SIZE2 := i2;

(* revision history

ks	6. dec. 2009 rev 1.0
	original version

*)

END_FUNCTION_BLOCK
