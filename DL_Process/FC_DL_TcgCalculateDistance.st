(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcgCalculateDistance
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/TcOpenGroup/TcOpen ｜ 原 POU CalculateDistance ｜ License MIT
 *                         来源文件：src/TcoAbstractions/src/XAE/XAE/TcoAbstractions/Robotics/CalculateDistance.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(2) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Tcg
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE TcoRoboticsCoordinates :
STRUCT
	{attribute  addProperty Name "<#Coordinate X#>"}     
	X : REAL;
	{attribute  addProperty Name "<#Coordinate Y#>"}     
	Y : REAL;
	{attribute  addProperty Name "<#Coordinate Z#>"}     
	Z : REAL;
	{attribute  addProperty Name "<#Coordinate Rx#>"}     
	Rx : REAL;
	{attribute  addProperty Name "<#Coordinate Ry#>"}     
	Ry : REAL;
	{attribute  addProperty Name "<#Coordinate Rz#>"}     
	Rz : REAL;	
END_STRUCT
END_TYPE

TYPE
    eTcoRoboticsDistance :
    (
        X := 1,
        Y := 2,
        Z := 3,
        XY := 4,
        XZ := 5,
        YZ := 6,
        XYZ := 7
    );
END_TYPE
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] inDistType         : eTcoRoboticsDistance ｜ 原文无注
// [IN   ] inP1               : TcoRoboticsCoordinates ｜ 原文无注
// [IN   ] inP2               : TcoRoboticsCoordinates ｜ 原文无注
// [RET  ] <return>           : REAL
// 依据 / source: 上游文档 https://github.com/TcOpenGroup/TcOpen（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := CalculateDistance(inDistType := 0, inP1 := stTmp, inP2 := stTmp);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION CalculateDistance : REAL
VAR_INPUT
	inDistType : eTcoRoboticsDistance;
	inP1 : TcoRoboticsCoordinates;
	inP2 : TcoRoboticsCoordinates;
END_VAR
CASE inDistType OF
	eTcoRoboticsDistance.X:
		CalculateDistance := SQRT(EXPT((inP1.X-inP2.X),2));	
	eTcoRoboticsDistance.Y:
		CalculateDistance := SQRT(EXPT((inP1.Y-inP2.Y),2));	
	eTcoRoboticsDistance.Z:
		CalculateDistance := SQRT(EXPT((inP1.Z-inP2.Z),2));	
	eTcoRoboticsDistance.XY:
		CalculateDistance := SQRT(EXPT((inP1.X-inP2.X),2)+EXPT((inP1.Y-inP2.Y),2));	
	eTcoRoboticsDistance.XZ:
		CalculateDistance := SQRT(EXPT((inP1.X-inP2.X),2)+EXPT((inP1.Z-inP2.Z),2));	
	eTcoRoboticsDistance.YZ:
		CalculateDistance := SQRT(EXPT((inP1.Y-inP2.Y),2)+EXPT((inP1.Z-inP2.Z),2));	
	eTcoRoboticsDistance.XYZ:
		CalculateDistance := SQRT(EXPT((inP1.X-inP2.X),2)+EXPT((inP1.Y-inP2.Y),2)+EXPT((inP1.Z-inP2.Z),2));	
END_CASE
END_FUNCTION
