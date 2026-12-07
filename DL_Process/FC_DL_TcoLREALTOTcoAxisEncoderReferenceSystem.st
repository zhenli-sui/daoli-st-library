(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoLREALTOTcoAxisEncoderReferenceSystem
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU LREAL_TO_Tco_AxisEncoderReferenceSystem ｜ License MIT
 *                         来源文件：src/TcoDrivesBeckhoff/src/XaeTcoDrivesBeckhoff/TcoDrivesBeckhoff/POUs/Conversions/LREAL_TO_Tco_AxisEncoderReferenceSystem.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE eAxisEncoderReferenceSystem :
(
	INCREMENTAL := 0,
	ABSOLUTE := 1,
	ABSOLUTE_MODULO := 2,
	ABSOLUTE_MULTITURN := 3,
	INCREMENTAL_SINGLETURN_ABSOLUTE := 4,
	ABSOLUTE_SINGLETURN := 5
);
END_TYPE

FUNCTION INTERNAL LREAL_TO_Tco_AxisEncoderReferenceSystem : BOOL
VAR_INPUT
	inValue:	LREAL;
END_VAR
VAR_IN_OUT
	TcoAxisEncoderReferenceSystem	:	eAxisEncoderReferenceSystem;
END_VAR
VAR 
	_value : INT;
END_VAR
_value := LREAL_TO_INT(inValue);
CASE _value OF
	eAxisEncoderReferenceSystem.ABSOLUTE :
		TcoAxisEncoderReferenceSystem	:=	eAxisEncoderReferenceSystem.ABSOLUTE;
		LREAL_TO_Tco_AxisEncoderReferenceSystem	:= TRUE;
	eAxisEncoderReferenceSystem.ABSOLUTE_MODULO :
		TcoAxisEncoderReferenceSystem	:=	eAxisEncoderReferenceSystem.ABSOLUTE_MODULO;
		LREAL_TO_Tco_AxisEncoderReferenceSystem	:= TRUE;
	eAxisEncoderReferenceSystem.ABSOLUTE_MULTITURN :
		TcoAxisEncoderReferenceSystem	:=	eAxisEncoderReferenceSystem.ABSOLUTE_MULTITURN;
		LREAL_TO_Tco_AxisEncoderReferenceSystem	:= TRUE;
	eAxisEncoderReferenceSystem.ABSOLUTE_SINGLETURN :
		TcoAxisEncoderReferenceSystem	:=	eAxisEncoderReferenceSystem.ABSOLUTE_SINGLETURN;
		LREAL_TO_Tco_AxisEncoderReferenceSystem	:= TRUE;
	eAxisEncoderReferenceSystem.INCREMENTAL :
		TcoAxisEncoderReferenceSystem	:=	eAxisEncoderReferenceSystem.INCREMENTAL;
		LREAL_TO_Tco_AxisEncoderReferenceSystem	:= TRUE;
	eAxisEncoderReferenceSystem.INCREMENTAL_SINGLETURN_ABSOLUTE :
		TcoAxisEncoderReferenceSystem	:=	eAxisEncoderReferenceSystem.INCREMENTAL_SINGLETURN_ABSOLUTE;
		LREAL_TO_Tco_AxisEncoderReferenceSystem	:= TRUE;
	ELSE
		LREAL_TO_Tco_AxisEncoderReferenceSystem := FALSE;
END_CASE
END_FUNCTION
