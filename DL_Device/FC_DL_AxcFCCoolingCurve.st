(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AxcFCCoolingCurve
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU FC_CoolingCurve ｜ License MIT
 *                         来源文件：Examples/HeatSupplyCircle/HeatingSupplySystem/ProgrammHalle/POUs/Components/FC_CoolingCurve.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fTempAmb           : REAL ｜ Ambient temerature
// [IN   ] fSlope             : REAL := -1 ｜ Slope of heatcurve
// [IN   ] fOffset            : REAL := 18 ｜ In °C; off set at T_amb=T_room °C
// [IN   ] ftr                : REAL := 24 ｜ In °C; the set room temperature
// [RET  ] <return>           : REAL
// 依据 / source: 上游文档 https://github.com/RWTH-EBC/AixOCAT（参数语义以该文档为准）
// 调用示例 / usage:  r := FC_CoolingCurve(fTempAmb := 1.0, fSlope := 1.0, fOffset := 1.0, ftr := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_CoolingCurve : REAL
VAR_INPUT
	fTempAmb 	: REAL; 		//Ambient temerature
	fSlope 		: REAL := -1; 	//Slope of heatcurve
	fOffset 	: REAL := 18;	//In °C; off set at T_amb=T_room °C
	ftr			: REAL := 24;	//In °C; the set room temperature
END_VAR
VAR
END_VAR
IF fTempAmb < ftr THEN
	FC_CoolingCurve := foffset;
ELSE
	FC_CoolingCurve := fOffset - (fTempAmb - ftR);
END_IF

END_FUNCTION
