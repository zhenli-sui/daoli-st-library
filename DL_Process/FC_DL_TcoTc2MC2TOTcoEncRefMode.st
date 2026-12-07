(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTc2MC2TOTcoEncRefMode
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU Tc2MC2_TO_Tco_EncRefMode ｜ License MIT
 *                         来源文件：src/TcoDrivesBeckhoff/src/XaeTcoDrivesBeckhoff/TcoDrivesBeckhoff/POUs/Conversions/Tc2MC2_TO_Tco_EncRefMode.TcPOU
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

FUNCTION INTERNAL Tc2MC2_TO_Tco_EncRefMode : BOOL
VAR_INPUT
	Tc2MC2EncRef:	Tc2_MC2.E_EncoderReferenceMode;
END_VAR
VAR_IN_OUT
	TcoEncRef	:	eEncoderReferenceMode;
END_VAR
CASE TcoEncRef OF
	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_DEFAULT :
		TcoEncRef	:=	eEncoderReferenceMode.ENCODERREFERENCEMODE_DEFAULT;
		Tc2MC2_TO_Tco_EncRefMode	:= TRUE;

	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_PLCCAM :
		TcoEncRef	:=	eEncoderReferenceMode.ENCODERREFERENCEMODE_PLCCAM;
		Tc2MC2_TO_Tco_EncRefMode	:= TRUE;

	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARESYNC :
		TcoEncRef	:=	eEncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARESYNC;
		Tc2MC2_TO_Tco_EncRefMode	:= TRUE;

	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARELATCHPOS :
		TcoEncRef	:=	eEncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARELATCHPOS;
		Tc2MC2_TO_Tco_EncRefMode	:= TRUE;

	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARELATCHNEG :
		TcoEncRef	:=	eEncoderReferenceMode.ENCODERREFERENCEMODE_HARDWARELATCHNEG;
		Tc2MC2_TO_Tco_EncRefMode	:= TRUE;

	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_SOFTWARESYNC :
		TcoEncRef	:=	eEncoderReferenceMode.ENCODERREFERENCEMODE_SOFTWARESYNC;
		Tc2MC2_TO_Tco_EncRefMode	:= TRUE;

	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_SOFTDRIVELATCHPOS :
		TcoEncRef	:=	eEncoderReferenceMode.ENCODERREFERENCEMODE_SOFTDRIVELATCHPOS;
		Tc2MC2_TO_Tco_EncRefMode	:= TRUE;

	Tc2_MC2.E_EncoderReferenceMode.ENCODERREFERENCEMODE_SOFTDRIVELATCHNEG :
		TcoEncRef	:=	eEncoderReferenceMode.ENCODERREFERENCEMODE_SOFTDRIVELATCHNEG;
		Tc2MC2_TO_Tco_EncRefMode	:= TRUE;

	ELSE
		Tc2MC2_TO_Tco_EncRefMode := FALSE;
END_CASE
END_FUNCTION
