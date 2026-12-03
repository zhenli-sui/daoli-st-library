(*==============================================================================
 * 组件名称 (Component)  : FB_DL_HllListOfINT
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/theshamot/Higher-Level-TwinCAT-3-Library ｜ 原 POU ListOfINT ｜ License ?
 *                         来源文件：TcList/HL3/Lists/ListOfINT/ListOfINT.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(1) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Hll
 * 免责 (Notice)         : 版权归上游作者，按 ? 条款使用
 *============================================================================*)
{attribute 'enable_dynamic_creation'}
TYPE NodeINT :
STRUCT
	data : INT;
	next : POINTER TO NodeINT;
END_STRUCT
END_TYPE
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [OUT  ] count              : UINT ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/theshamot/Higher-Level-TwinCAT-3-Library（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  ListOfINT();  // 本 FB 无输入实参，直接调用
//   输出 count 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK ListOfINT
VAR_INPUT
END_VAR
VAR_OUTPUT
	count : UINT;
END_VAR
VAR
	head : POINTER TO NodeINT := NULL;
	tail : POINTER TO NodeINT := NULL;
END_VAR

// linked list implementation reference:
// https://www.codesdope.com/blog/article/c-linked-lists-in-c-singly-linked-list/


END_FUNCTION_BLOCK
