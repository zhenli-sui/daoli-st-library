(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTcoTOTc2MC2HomingMode
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU Tco_TO_Tc2MC2_HomingMode ｜ License MIT
 *                         来源文件：src/TcoDrivesBeckhoff/src/XaeTcoDrivesBeckhoff/TcoDrivesBeckhoff/POUs/Conversions/Tco_TO_Tc2MC2_HomingMode.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE eHomingMode : 
(
	MC_DefaultHoming	:=	0,	 
	MC_Direct			:=	4, 
	MC_ForceCalibration	:=	7, 
	MC_ResetCalibration	:=	8 
)	INT;
END_TYPE

FUNCTION INTERNAL Tco_TO_Tc2MC2_HomingMode : BOOL
VAR_INPUT
	TcoHomingMode	:	eHomingMode;
END_VAR
VAR_IN_OUT
	Tc2MC2HomingMode:	Tc2_MC2.MC_HomingMode;
END_VAR
CASE TcoHomingMode OF
	eHomingMode.MC_DefaultHoming :
		Tc2MC2HomingMode	:=	Tc2_MC2.MC_HomingMode.MC_DefaultHoming;
		Tco_TO_Tc2MC2_HomingMode	:= TRUE;
		
	eHomingMode.MC_Direct :
		Tc2MC2HomingMode	:=	Tc2_MC2.MC_HomingMode.MC_Direct;
		Tco_TO_Tc2MC2_HomingMode	:= TRUE;
		
	eHomingMode.MC_ForceCalibration :
		Tc2MC2HomingMode	:=	Tc2_MC2.MC_HomingMode.MC_ForceCalibration;
		Tco_TO_Tc2MC2_HomingMode	:= TRUE;
		
	eHomingMode.MC_ResetCalibration :
		Tc2MC2HomingMode	:=	Tc2_MC2.MC_HomingMode.MC_ResetCalibration;
		Tco_TO_Tc2MC2_HomingMode	:= TRUE;

	ELSE
		Tco_TO_Tc2MC2_HomingMode := FALSE;
END_CASE
END_FUNCTION
