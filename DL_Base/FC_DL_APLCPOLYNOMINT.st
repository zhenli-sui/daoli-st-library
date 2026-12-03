(*==============================================================================
 * 组件名称 (Component)  : FC_DL_APLCPOLYNOMINT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU POLYNOM_INT ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/POLYNOM_INT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] X                  : REAL ｜ 原文无注
// [IN   ] XY                 : ARRAY[1..5, 0..1] OF REAL ｜ 原文无注
// [IN   ] Pts                : INT ｜ 原文无注
// [RET  ] <return>           : REAL
// 依据 / source: 上游文档 https://github.com/cangkui/AutoPLC（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := POLYNOM_INT(X := 1.0, XY := aRef, Pts := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION POLYNOM_INT : REAL
VAR_INPUT
    X : REAL;
    XY : ARRAY[1..5, 0..1] OF REAL; 
    Pts : INT;
END_VAR

VAR
    I : INT;
    J : INT;
    stop : INT;
END_VAR
(*make sure n is bound within the array size *)
pts := MIN(pts, 5);

(* this part is only to calculate the polynom parameters, which are then stores in the Y array
	the array values, it is not needed during runtime, unless the parameters will change during runtime
	the remaining code without this setup code can be used within a function to calculate specific functions
	the content of the arrays is then used as constant values within the function *)

FOR i := 1 TO pts DO
	stop := i + 1;
   	FOR j := pts TO stop BY -1 DO
   		XY[j,1] := (XY[j,1] - XY[j-1,1]) / (XY[j,0] - XY[j-i,0]);
	END_FOR;
END_FOR;


(* this part is the actual calculation *)
POLYNOM_INT := 0.0;
FOR i := pts TO 1 BY -1 DO
       POLYNOM_INT := POLYNOM_INT * (X - XY[i,0]) + XY[i,1];
END_FOR;


(* revision history
hm	8. okt 2007	rev 1.0
	original version

hm	17. dec 2007	rev 1.1
	init makes no sense for a function

hm	22. feb 2008	rev 1.2
	improved performance

hm	10. mar. 2009	rev 1.3
	changed syntax of real constants to 0.0

*)

END_FUNCTION
