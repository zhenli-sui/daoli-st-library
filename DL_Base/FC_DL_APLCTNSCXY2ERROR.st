(*==============================================================================
 * 组件名称 (Component)  : FC_DL_APLCTNSCXY2ERROR
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/cangkui/AutoPLC ｜ 原 POU TN_SC_XY2_ERROR ｜ License MIT
 *                         来源文件：data/rag_data/st/st_case_code/TN_SC_XY2_ERROR.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-APLC
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] X1                 : INT ｜ 原文无注
// [IN   ] Y1                 : INT ｜ 原文无注
// [IN   ] X2                 : INT ｜ 原文无注
// [IN   ] Y2                 : INT ｜ 原文无注
// [RET  ] <return>           : BOOL
// 依据 / source: 上游文档 https://github.com/cangkui/AutoPLC（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := TN_SC_XY2_ERROR(X1 := 1, Y1 := 1, X2 := 1, Y2 := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION TN_SC_XY2_ERROR : BOOL
VAR_INPUT
    X1 : INT;    
    Y1 : INT;    
    X2 : INT;    
    Y2 : INT;    
END_VAR
(* min und max werte prüfen *)
TN_SC_XY2_ERROR := Y1 < 0 OR X1 < 0 OR Y2 < 0 OR X2 < 0 OR Y1 > 23 OR X1 > 79 OR Y2 > 23 OR X2 > 79;

(* revision history
ks	10. mai. 2010	rev 1.0
	original version
*)

END_FUNCTION
