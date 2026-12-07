(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTc2MC2TOTcoDirection
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU Tc2MC2_TO_Tco_Direction ｜ License MIT
 *                         来源文件：src/TcoDrivesBeckhoff/src/XaeTcoDrivesBeckhoff/TcoDrivesBeckhoff/POUs/Conversions/Tc2MC2_TO_Tco_Direction.TcPOU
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

FUNCTION INTERNAL Tc2MC2_TO_Tco_Direction : BOOL
VAR_INPUT
	Tc2MC2Direction	:	Tc2_MC2.MC_Direction;
END_VAR
VAR_IN_OUT
	TcoDirection	:	eDirection;
END_VAR
CASE Tc2MC2Direction OF
	Tc2_MC2.MC_Direction.MC_Current_Direction :
		TcoDirection	:=	eDirection.MC_Current_Direction;
		Tc2MC2_TO_Tco_Direction	:= TRUE;
		
	Tc2_MC2.MC_Direction.MC_Negative_Direction :
		TcoDirection	:=	eDirection.MC_Negative_Direction;
		Tc2MC2_TO_Tco_Direction	:= TRUE;
		
	Tc2_MC2.MC_Direction.MC_Positive_Direction :
		TcoDirection	:=	eDirection.MC_Positive_Direction;
		Tc2MC2_TO_Tco_Direction	:= TRUE;
		
	Tc2_MC2.MC_Direction.MC_Shortest_Way :
		TcoDirection	:=	eDirection.MC_Shortest_Way;
		Tc2MC2_TO_Tco_Direction	:= TRUE;
		
	Tc2_MC2.MC_Direction.MC_Undefined_Direction :
		TcoDirection	:=	eDirection.MC_Undefined_Direction;
		Tc2MC2_TO_Tco_Direction	:= TRUE;

	ELSE
		Tc2MC2_TO_Tco_Direction := FALSE;
END_CASE
END_FUNCTION
