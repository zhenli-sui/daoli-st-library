(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TSTWFROUNDLREAL
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Technical-Software-Solutions/twincat-tools ｜ 原 POU F_ROUND_LREAL ｜ License MIT
 *                         来源文件：TwinCAT Tools/twincat-tools/POUs/Round/F_ROUND_LREAL.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TSTW
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*
:Info: See <https://github.com/hganchev/twincat-tools/tree/main/TwinCAT%20Tools/twincat-tools/POUs/Round/>
:Author: hganchev <https://github.com/hganchev/>

**Description:**
The F_ROUND_LREAL function is a custom function in TwinCAT that allows you to round a real number to a 
specified number of decimal places.

**Input Parameters:**

- rValue(Input): The lreal number that you want to round.

- iDecimalPlaces(Input): The number of decimal places to round to.

**Return Value:**
F_ROUND_LREAL returns a LREAL value that represents the rounded result of the input number with the specified decimal places.It rounds to higher number if the lef value is bigger or equal than 0.5.

**Usage Example:**

.. code::

	VAR
		MyValue : LREAL := 3.14159;
		RoundedValue : LREAL;
	END_VAR
	
	RoundedValue := F_ROUND_LREAL(MyValue, 2);

In this example, the MyValue variable represents the real number that you want to round. 
The F_ROUND_LREAL function is then used to round MyValue to 2 decimal places. 
The result is stored in the RoundedValue variable.

After executing the code, RoundedValue will contain the rounded value of MyValue with 2 decimal places.
*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] rValue             : LREAL ｜ Input Value
// [IN   ] iDecimalPlaces     : INT ｜ Numbers after decimal point
// [RET  ] <return>           : LREAL
// 依据 / source: 上游文档 https://github.com/Technical-Software-Solutions/twincat-tools（参数语义以该文档为准）
// 调用示例 / usage:  r := F_ROUND_LREAL(rValue := 1.0, iDecimalPlaces := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION F_ROUND_LREAL : LREAL
VAR_INPUT
	rValue			: LREAL; // Input Value
	iDecimalPlaces	: INT; 	// Numbers after decimal point
END_VAR
VAR
	rOutValue		: LREAL;
	rLeftValue		: LREAL;
END_VAR
rOutValue := rValue * EXPT(10,iDecimalPlaces);
rLeftValue := rOutValue - TRUNC(rOutValue);
rOutValue := DINT_TO_LREAL(TRUNC(rOutValue));

IF rLeftValue >= 0.5 THEN
	rOutValue := rOutValue + 1;
ELSIF rLeftValue <= -0.5 THEN
	rOutValue := rOutValue - 1;
END_IF

F_ROUND_LREAL := rOutValue / EXPT(10, iDecimalPlaces);
END_FUNCTION
