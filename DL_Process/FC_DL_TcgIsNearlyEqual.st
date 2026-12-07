(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcgIsNearlyEqual
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/TcOpenGroup/TcOpen ｜ 原 POU IsNearlyEqual ｜ License MIT
 *                         来源文件：src/TcoAbstractions/src/XAE/XAE/TcoAbstractions/Robotics/IsNearlyEqual.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Tcg
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] Coordinate1        : REAL ｜ 原文无注
// [IN   ] Coordinate2        : REAL ｜ 原文无注
// [IN   ] Epsilon            : REAL ｜ 原文无注
// [RET  ] <return>           : bool
// 依据 / source: 上游文档 https://github.com/TcOpenGroup/TcOpen（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := IsNearlyEqual(Coordinate1 := 1.0, Coordinate2 := 1.0, Epsilon := 1.0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION  IsNearlyEqual : bool
VAR_INPUT
	Coordinate1 : REAL;
	Coordinate2 : REAL;
	Epsilon : REAL; 
END_VAR
VAR
	AbsCoordinate1 : REAL;
	AbsCoordinate2 : REAL;
	Diff : REAL;
	Denominator : LREAL;
END_VAR
IsNearlyEqual := FALSE;
AbsCoordinate1 := ABS(Coordinate1);
AbsCoordinate2 := ABS (Coordinate2);
Diff := ABS(Coordinate1-Coordinate2) ;
Denominator := AbsCoordinate1;
Denominator := Denominator + AbsCoordinate2;

IF Epsilon < 0 THEN
	RETURN;
END_IF	
	
IF Coordinate1 = Coordinate2 THEN
	IsNearlyEqual := TRUE;
ELSIF (Coordinate1 = 0 OR Coordinate2 = 0) AND Diff <= Epsilon THEN 
	IsNearlyEqual := Diff <= Epsilon;
ELSE
	IsNearlyEqual := Diff / Denominator <= Epsilon;
END_IF;  

END_FUNCTION
