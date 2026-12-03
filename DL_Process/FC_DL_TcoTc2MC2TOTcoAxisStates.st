(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTc2MC2TOTcoAxisStates
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU Tc2MC2_TO_Tco_AxisStates ｜ License MIT
 *                         来源文件：src/TcoDrivesBeckhoff/src/XaeTcoDrivesBeckhoff/TcoDrivesBeckhoff/POUs/Conversions/Tc2MC2_TO_Tco_AxisStates.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE eAxisStates : 
(
	MC_AXISSTATE_UNDEFINED              :=	0,
	MC_AXISSTATE_DISABLED               :=	1,
	MC_AXISSTATE_STANDSTILL             :=	2,
	MC_AXISSTATE_ERRORSTOP              :=	3,
	MC_AXISSTATE_STOPPING               :=	4,
	MC_AXISSTATE_HOMING                 :=	5,
	MC_AXISSTATE_DISCRETEMOTION         :=	6,
	MC_AXISSTATE_CONTINOUSMOTION		:=	7,
	MC_AXISSTATE_SYNCHRONIZEDMOTION     :=	8
); 
END_TYPE

FUNCTION INTERNAL Tc2MC2_TO_Tco_AxisStates : BOOL
VAR_INPUT
	Tc2MC2AxisStates:	Tc2_MC2.MC_AxisStates;
END_VAR
VAR_IN_OUT
	TcoAxisStates	:	eAxisStates;
END_VAR
CASE TcoAxisStates OF
	Tc2_MC2.MC_AxisStates.MC_AXISSTATE_CONTINOUSMOTION :
		TcoAxisStates	:=	eAxisStates.MC_AXISSTATE_CONTINOUSMOTION;
		Tc2MC2_TO_Tco_AxisStates	:= TRUE;
		
	Tc2_MC2.MC_AxisStates.MC_AXISSTATE_DISABLED :
		TcoAxisStates	:=	eAxisStates.MC_AXISSTATE_DISABLED;
		Tc2MC2_TO_Tco_AxisStates	:= TRUE;
		
	Tc2_MC2.MC_AxisStates.MC_AXISSTATE_DISCRETEMOTION :
		TcoAxisStates	:=	eAxisStates.MC_AXISSTATE_DISCRETEMOTION;
		Tc2MC2_TO_Tco_AxisStates	:= TRUE;
		
	Tc2_MC2.MC_AxisStates.MC_AXISSTATE_ERRORSTOP :
		TcoAxisStates	:=	eAxisStates.MC_AXISSTATE_ERRORSTOP;
		Tc2MC2_TO_Tco_AxisStates	:= TRUE;
		
	Tc2_MC2.MC_AxisStates.MC_AXISSTATE_HOMING :
		TcoAxisStates	:=	eAxisStates.MC_AXISSTATE_HOMING;
		Tc2MC2_TO_Tco_AxisStates	:= TRUE;
		
	Tc2_MC2.MC_AxisStates.MC_AXISSTATE_STANDSTILL :
		TcoAxisStates	:=	eAxisStates.MC_AXISSTATE_STANDSTILL;
		Tc2MC2_TO_Tco_AxisStates	:= TRUE;
		
	Tc2_MC2.MC_AxisStates.MC_AXISSTATE_STOPPING :
		TcoAxisStates	:=	eAxisStates.MC_AXISSTATE_STOPPING;
		Tc2MC2_TO_Tco_AxisStates	:= TRUE;
		
	Tc2_MC2.MC_AxisStates.MC_AXISSTATE_SYNCHRONIZEDMOTION :
		TcoAxisStates	:=	eAxisStates.MC_AXISSTATE_SYNCHRONIZEDMOTION;
		Tc2MC2_TO_Tco_AxisStates	:= TRUE;
		
	Tc2_MC2.MC_AxisStates.MC_AXISSTATE_UNDEFINED :
		TcoAxisStates	:=	eAxisStates.MC_AXISSTATE_UNDEFINED;
		Tc2MC2_TO_Tco_AxisStates	:= TRUE;
		
	ELSE
		Tc2MC2_TO_Tco_AxisStates := FALSE;
END_CASE
END_FUNCTION
