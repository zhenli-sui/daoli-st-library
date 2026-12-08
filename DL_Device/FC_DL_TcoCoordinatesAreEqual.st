(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoCoordinatesAreEqual
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tco ｜ 原 POU COORDINATESAREEQUAL ｜ License MIT
 *                         来源文件：TcOpen-dev/src/TcoAbstractions/src/XAE/XAE/TcoAbstractions/Robotics/CoordinatesAreEqual.TcPOU
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 1 个（已改名）；依赖件：ISNEARLYEQUAL
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE TcoRoboticsCoordinates :
STRUCT

	X : REAL;

	Y : REAL;

	Z : REAL;

	Rx : REAL;

	Ry : REAL;

	Rz : REAL;	
END_STRUCT
END_TYPE


FUNCTION FC_DL_TcoCoordinatesAreEqual : bool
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
FC_DL_TcoCoordinatesAreEqual :=	IsNearlyEqual(Coordinates1.X,Coordinates2.X,EpsilonX)  AND
						IsNearlyEqual(Coordinates1.Y,Coordinates2.Y,EpsilonY)  AND
						IsNearlyEqual(Coordinates1.Z,Coordinates2.Z,EpsilonZ)  AND
						IsNearlyEqual(Coordinates1.Rx,Coordinates2.Rx,EpsilonRx)  AND
						IsNearlyEqual(Coordinates1.Ry,Coordinates2.Ry,EpsilonRy)  AND
						IsNearlyEqual(Coordinates1.Rz,Coordinates2.Rz,EpsilonRz);

END_FUNCTION

