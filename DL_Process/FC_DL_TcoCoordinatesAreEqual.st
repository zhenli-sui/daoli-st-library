(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoCoordinatesAreEqual
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU CoordinatesAreEqual ｜ License MIT
 *                         来源文件：src/TcoAbstractions/src/XAE/XAE/TcoAbstractions/Robotics/CoordinatesAreEqual.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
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

FUNCTION CoordinatesAreEqual : bool
VAR_INPUT
	Coordinates1 : TcoRoboticsCoordinates;
	Coordinates2 : TcoRoboticsCoordinates;
	EpsilonX : REAL; 
	EpsilonY : REAL; 
	EpsilonZ : REAL; 
	EpsilonRx : REAL; 
	EpsilonRy : REAL; 
	EpsilonRz : REAL; 
END_VAR

VAR
	
END_VAR
CoordinatesAreEqual :=	IsNearlyEqual(Coordinates1.X,Coordinates2.X,EpsilonX)  AND
						IsNearlyEqual(Coordinates1.Y,Coordinates2.Y,EpsilonY)  AND
						IsNearlyEqual(Coordinates1.Z,Coordinates2.Z,EpsilonZ)  AND
						IsNearlyEqual(Coordinates1.Rx,Coordinates2.Rx,EpsilonRx)  AND
						IsNearlyEqual(Coordinates1.Ry,Coordinates2.Ry,EpsilonRy)  AND
						IsNearlyEqual(Coordinates1.Rz,Coordinates2.Rz,EpsilonRz);

END_FUNCTION
