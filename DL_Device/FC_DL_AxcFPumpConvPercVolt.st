(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AxcFPumpConvPercVolt
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU F_PumpConvPercVolt ｜ License MIT
 *                         来源文件：Examples/HeatPumpTestBenchControl/HeatPumpTestBenchControl/HeatPumpTestBenchControl/POUs/Write/F_PumpConvPercVolt.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nPercentRPM        : USINT ｜ 原文无注
// [RET  ] <return>           : REAL
// 依据 / source: 上游文档 https://github.com/RWTH-EBC/AixOCAT（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := F_PumpConvPercVolt(nPercentRPM := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION F_PumpConvPercVolt : REAL
VAR_INPUT
	nPercentRPM		:	USINT;
END_VAR
VAR
	fVolt			:	REAL;
END_VAR
//converts the relative pump rpm in percent to a voltage signal
(*
<0.5V		: cable break detection - pump runs at minimum speed (emergency operation)
0.5V - 1V	: pump stops
1V - 3V		: pump runs at minimum speed (starting)
2V - 3V		: pump runs at minimum speed (operation)
3V - 10V	: speed varies linear between minimum and maximum
*)
fVolt	:=	3 + (10 - 3)*(USINT_TO_SINT(nPercentRPM)/100);

//assign output
F_PumpConvPercVolt	:=	fVolt;
END_FUNCTION
