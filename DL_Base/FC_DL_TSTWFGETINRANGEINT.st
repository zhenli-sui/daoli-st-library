(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TSTWFGETINRANGEINT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Technical-Software-Solutions/twincat-tools ｜ 原 POU F_GET_IN_RANGE_INT ｜ License MIT
 *                         来源文件：TwinCAT Tools/twincat-tools/POUs/Range/F_GET_IN_RANGE_INT.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TSTW
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*
:Info: See <https://github.com/hganchev/twincat-tools/tree/main/TwinCAT%20Tools/twincat-tools/POUs/Range/>
:Author: hganchev <https://github.com/hganchev/>

**Description:**

The F_GET_IN_RANGE_INT function is a custom function in TwinCAT that allows you to map an input integer value from one range to another range.

**Parameters:**

- value (Input): The input integer value that you want to map to the target range.
- range_max (Input): The maximum value of the target range.
- range_min (Input): The minimum value of the target range.
- value_max (Input): The maximum value of the input value range.
- value_min (Input): The minimum value of the input value range.

**Return Value:**

F_GET_IN_RANGE_INT returns an INT value that represents the mapped integer value from the input range to the target range.

**Usage Example:**

.. code::

	VAR
		InputValue : INT := 50;
		MappedValue : INT;
	END_VAR

	// Map InputValue from the range [0, 100] to the range [500, 1000]
	MappedValue := F_GET_IN_RANGE_INT(InputValue, 1000, 500, 100, 0);

In this example, the InputValue variable represents the integer value that you want to map. 
The F_GET_IN_RANGE_INT function is then used to map InputValue from the range [0, 100] to the range [500, 1000]. 
The result is stored in the MappedValue variable.

After executing the code, MappedValue will be equal to 750.
*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] value              : INT ｜ Where range max/min is the range you want to fit the value
// [IN   ] range_max          : INT ｜ Where range max/min is the range you want to fit the value
// [IN   ] range_min          : INT ｜ Where range max/min is the range you want to fit the value
// [IN   ] value_max          : INT ｜ Where range max/min is the range you want to fit the value
// [IN   ] value_min          : INT ｜ Where range max/min is the range you want to fit the value
// [RET  ] <return>           : INT
// 依据 / source: 上游文档 https://github.com/Technical-Software-Solutions/twincat-tools（参数语义以该文档为准）
// 调用示例 / usage:  r := F_GET_IN_RANGE_INT(value := 1, range_max := 1, range_min := 1, value_max := 1, value_min := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION F_GET_IN_RANGE_INT : INT
VAR_INPUT
	value, range_max, range_min, value_max, value_min : INT; // Where range max/min is the range you want to fit the value
END_VAR
VAR
END_VAR
F_GET_IN_RANGE_INT := ((LIMIT(value_min, value, value_max) - value_min)*(range_max - range_min))/(value_max-value_min) + range_min;
END_FUNCTION
