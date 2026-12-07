(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTcoTOTc2MC2Direction
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU Tco_TO_Tc2MC2_Direction ｜ License MIT
 *                         来源文件：src/TcoDrivesBeckhoff/src/XaeTcoDrivesBeckhoff/TcoDrivesBeckhoff/POUs/Conversions/Tco_TO_Tc2MC2_Direction.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE eDirection :
(
    MC_Positive_Direction 	:=	1,
    MC_Shortest_Way 		:=	2,
    MC_Negative_Direction 	:=	3,
    MC_Current_Direction	:=	4,
	MC_Undefined_Direction	:=	128
)	INT;
END_TYPE

FUNCTION INTERNAL Tco_TO_Tc2MC2_Direction : BOOL
VAR_INPUT
	TcoDirection	:	eDirection;
END_VAR
VAR_IN_OUT
	Tc2MC2Direction	:	Tc2_MC2.MC_Direction;
END_VAR
CASE TcoDirection OF
	eDirection.MC_Current_Direction :
		Tc2MC2Direction	:=	Tc2_MC2.MC_Direction.MC_Current_Direction;
		Tco_TO_Tc2MC2_Direction	:= TRUE;
		
	eDirection.MC_Negative_Direction :
		Tc2MC2Direction	:=	Tc2_MC2.MC_Direction.MC_Negative_Direction;
		Tco_TO_Tc2MC2_Direction	:= TRUE;
		
	eDirection.MC_Positive_Direction :
		Tc2MC2Direction	:=	Tc2_MC2.MC_Direction.MC_Positive_Direction;
		Tco_TO_Tc2MC2_Direction	:= TRUE;
		
	eDirection.MC_Shortest_Way :
		Tc2MC2Direction	:=	Tc2_MC2.MC_Direction.MC_Shortest_Way;
		Tco_TO_Tc2MC2_Direction	:= TRUE;
		
	eDirection.MC_Undefined_Direction :
		Tc2MC2Direction	:=	Tc2_MC2.MC_Direction.MC_Undefined_Direction;
		Tco_TO_Tc2MC2_Direction	:= TRUE;
	ELSE
		Tco_TO_Tc2MC2_Direction := FALSE;
END_CASE
END_FUNCTION
