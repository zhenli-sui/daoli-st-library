(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TSTWFINBOUNDSARRAYINT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Technical-Software-Solutions/twincat-tools ｜ 原 POU F_IN_BOUNDS_ARRAY_INT ｜ License MIT
 *                         来源文件：TwinCAT Tools/twincat-tools/POUs/Range/F_IN_BOUNDS_ARRAY_INT.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TSTW
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*
:Info: See <https://github.com/hganchev/twincat-tools/tree/main/TwinCAT%20Tools/twincat-tools/POUs/Range/>
:Author: hganchev <https://github.com/hganchev/>

**Description:**

The F_IN_BOUNDS_ARRAY_INT function is a custom function in TwinCAT that checks if an index is within the bounds of an integer array.

**Parameters:**

- index (Input): The index to check whether it is within the bounds of the array. 
- arrayIn (Input/Output): The integer array against which the index is checked.

**Return Value:**

F_IN_BOUNDS_ARRAY_INT returns a BOOL value. It is set to TRUE if the index is within the bounds of the array; otherwise, it is set to FALSE.

**Usage Example:**

.. code::

	VAR
		MyArray : ARRAY[1..5] OF INT := [10, 20, 30, 40, 50];
		MyIndex : DINT := 3;
		IsInBounds : BOOL;
	END_VAR
	
	IsInBounds := F_IN_BOUNDS_ARRAY_INT(MyIndex, MyArray);
	
In this example, the MyArray variable represents an integer array with elements [10, 20, 30, 40, 50]. 
The MyIndex variable contains the index that you want to check. 
The F_IN_BOUNDS_ARRAY_INT function is then used to check whether MyIndex is within the bounds of MyArray. 
The result is stored in the IsInBounds variable.

After executing the code, IsInBounds will be set to TRUE since the value of MyIndex (3) is within the bounds of MyArray.
*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] index              : DINT ｜ 原文无注
// [INOUT] arrayIn            : ARRAY[*] OF INT ｜ 原文无注
// [RET  ] <return>           : BOOL
// 依据 / source: 上游文档 https://github.com/Technical-Software-Solutions/twincat-tools（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := F_IN_BOUNDS_ARRAY_INT(index := 1, arrayIn := aRef);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION F_IN_BOUNDS_ARRAY_INT : BOOL
VAR_INPUT
	index		: DINT;
END_VAR
VAR_IN_OUT
	arrayIn		: ARRAY[*] OF INT;
END_VAR
VAR
	
END_VAR
F_IN_BOUNDS_ARRAY_INT := index <= UPPER_BOUND(arrayIn, 1) AND index >= LOWER_BOUND(arrayIn, 1);

END_FUNCTION
