(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTcoTOTc2MC2EncRefMode
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU Tco_TO_Tc2MC2_EncRefMode ｜ License MIT
 *                         来源文件：src/TcoDrivesBeckhoff/src/XaeTcoDrivesBeckhoff/TcoDrivesBeckhoff/POUs/Conversions/Tco_TO_Tc2MC2_EncRefMode.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE eEncoderReferenceMode : 
(
	ENCODERREFERENCEMODE_DEFAULT			:=	0,
	ENCODERREFERENCEMODE_PLCCAM				:=	1,
	ENCODERREFERENCEMODE_HARDWARESYNC		:=	2,
	ENCODERREFERENCEMODE_HARDWARELATCHPOS	:=	3,
	ENCODERREFERENCEMODE_HARDWARELATCHNEG	:=	4,
	ENCODERREFERENCEMODE_SOFTWARESYNC		:=	5,
	ENCODERREFERENCEMODE_SOFTDRIVELATCHPOS	:=	6,
	ENCODERREFERENCEMODE_SOFTDRIVELATCHNEG	:=	7
)	UDINT; 
END_TYPE

FUNCTION INTERNAL Tco_TO_Tc2MC2_EncRefMode : BOOL
VAR_INPUT
	TcoEncRef	:	eEncoderReferenceMode;
END_VAR
VAR_IN_OUT
	Tc2MC2EncRef:	Tc2_MC2.E_EncoderReferenceMode;
END_VAR
CASE TcoEncRef OF
	eEncoderReferenceMode.ENCODERREFERENCEMODE_DEFAULT :
		Tc2MC2EncRef	:=	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_DEFAULT;
		Tco_TO_Tc2MC2_EncRefMode	:= TRUE;

	eEncoderReferenceMode.ENCODERREFERENCEMODE_PLCCAM :
		Tc2MC2EncRef	:=	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_PLCCAM;
		Tco_TO_Tc2MC2_EncRefMode	:= TRUE;

	eEncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARESYNC :
		Tc2MC2EncRef	:=	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARESYNC;
		Tco_TO_Tc2MC2_EncRefMode	:= TRUE;

	eEncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARELATCHPOS :
		Tc2MC2EncRef	:=	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARELATCHPOS;
		Tco_TO_Tc2MC2_EncRefMode	:= TRUE;

	eEncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARELATCHNEG :
		Tc2MC2EncRef	:=	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARELATCHNEG;
		Tco_TO_Tc2MC2_EncRefMode	:= TRUE;

	eEncoderReferenceMode.ENCODERREFERENCEMODE_SOFTWARESYNC :
		Tc2MC2EncRef	:=	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_SOFTWARESYNC;
		Tco_TO_Tc2MC2_EncRefMode	:= TRUE;

	eEncoderReferenceMode.ENCODERREFERENCEMODE_SOFTDRIVELATCHPOS :
		Tc2MC2EncRef	:=	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_SOFTDRIVELATCHPOS;
		Tco_TO_Tc2MC2_EncRefMode	:= TRUE;

	eEncoderReferenceMode.ENCODERREFERENCEMODE_SOFTDRIVELATCHNEG :
		Tc2MC2EncRef	:=	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_SOFTDRIVELATCHNEG;
		Tco_TO_Tc2MC2_EncRefMode	:= TRUE;

	ELSE
		Tco_TO_Tc2MC2_EncRefMode := FALSE;
END_CASE
END_FUNCTION
