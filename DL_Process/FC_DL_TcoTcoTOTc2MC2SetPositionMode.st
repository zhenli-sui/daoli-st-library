(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTcoTOTc2MC2SetPositionMode
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU Tco_TO_Tc2MC2_SetPositionMode ｜ License MIT
 *                         来源文件：src/TcoDrivesBeckhoff/src/XaeTcoDrivesBeckhoff/TcoDrivesBeckhoff/POUs/Conversions/Tco_TO_Tc2MC2_SetPositionMode.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE eSetPositionMode :
(
	Absolute	:=	0,
	Relative	:=	1
);
END_TYPE

FUNCTION INTERNAL Tco_TO_Tc2MC2_SetPositionMode : BOOL
VAR_INPUT
	TcoSetPositionMode		:	eSetPositionMode;
END_VAR

VAR_IN_OUT
	Tc2MC2SetPositionMode	:	BOOL;
END_VAR
CASE TcoSetPositionMode OF
	eSetPositionMode.Absolute :
		Tc2MC2SetPositionMode	:=	TRUE;
		Tco_TO_Tc2MC2_SetPositionMode	:= TRUE;
		
	eSetPositionMode.Relative  :
		Tc2MC2SetPositionMode	:=	FALSE;
		Tco_TO_Tc2MC2_SetPositionMode	:= TRUE;

	ELSE
		Tco_TO_Tc2MC2_SetPositionMode := FALSE;
END_CASE
END_FUNCTION
