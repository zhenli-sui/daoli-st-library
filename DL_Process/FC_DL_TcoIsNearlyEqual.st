(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoIsNearlyEqual
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU IsNearlyEqual ｜ License MIT
 *                         来源文件：src/TcoAbstractions/src/XAE/XAE/TcoAbstractions/Robotics/IsNearlyEqual.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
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
