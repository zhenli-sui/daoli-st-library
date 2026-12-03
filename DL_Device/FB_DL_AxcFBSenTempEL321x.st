(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcFBSenTempEL321x
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU FB_SenTempEL321x ｜ License MIT
 *                         来源文件：Examples/HeatSupplyCircle/HeatingSupplySystem/ProgrammHalle/POUs/Components/FB_SenTempEL321x.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [OUT  ] T                  : REAL ｜ calculated temperature
// 依据 / source: 上游文档 https://github.com/RWTH-EBC/AixOCAT（参数语义以该文档为准）
// 调用示例 / usage:  FB_SenTempEL321x();  // 本 FB 无输入实参，直接调用
//   输出 T 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_SenTempEL321x
VAR_INPUT
END_VAR
VAR_OUTPUT
	T : REAL;				// calculated temperature
END_VAR
VAR
	TempRaw  AT %I* : INT;  //Value from Terminal
		
END_VAR
T := INT_TO_REAL(TempRaw) / 10;
END_FUNCTION_BLOCK
