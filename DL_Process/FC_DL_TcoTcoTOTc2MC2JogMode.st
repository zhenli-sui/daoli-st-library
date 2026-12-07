(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTcoTOTc2MC2JogMode
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU Tco_TO_Tc2MC2_JogMode ｜ License MIT
 *                         来源文件：src/TcoDrivesBeckhoff/src/XaeTcoDrivesBeckhoff/TcoDrivesBeckhoff/POUs/Conversions/Tco_TO_Tc2MC2_JogMode.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE eJogMode :
(
	MC_JOGMODE_STANDARD_SLOW, (* motion with standard jog parameters for slow motion *)
    MC_JOGMODE_STANDARD_FAST, (* motion with standard jog parameters for fast motion *)
    MC_JOGMODE_CONTINOUS, (* axis moves as long as the jog button is pressed using parameterized dynamics *)
    MC_JOGMODE_INCHING, (* axis moves for a certain relative distance *)
    MC_JOGMODE_INCHING_MODULO (* axis moves for a certain relative distance - stop position is rounded to the distance value *)
);
END_TYPE

FUNCTION INTERNAL Tco_TO_Tc2MC2_JogMode : BOOL
VAR_INPUT
	TcoJogMode		:	eJogMode;
END_VAR

VAR_IN_OUT
	Tc2MC2JogMode	:	Tc2_MC2.E_JogMode;
END_VAR
CASE TcoJogMode OF
	eJogMode.MC_JOGMODE_STANDARD_SLOW :
		Tc2MC2JogMode	:=	Tc2_MC2.E_JogMode.MC_JOGMODE_STANDARD_SLOW;
		Tco_TO_Tc2MC2_JogMode	:= TRUE;
		
	eJogMode.MC_JOGMODE_STANDARD_FAST :
		Tc2MC2JogMode	:=	Tc2_MC2.E_JogMode.MC_JOGMODE_STANDARD_FAST;
		Tco_TO_Tc2MC2_JogMode	:= TRUE;
		
	eJogMode.MC_JOGMODE_CONTINOUS :
		Tc2MC2JogMode	:=	Tc2_MC2.E_JogMode.MC_JOGMODE_CONTINOUS;
		Tco_TO_Tc2MC2_JogMode	:= TRUE;
		
	eJogMode.MC_JOGMODE_INCHING :
		Tc2MC2JogMode	:=	Tc2_MC2.E_JogMode.MC_JOGMODE_INCHING;
		Tco_TO_Tc2MC2_JogMode	:= TRUE;
		
	eJogMode.MC_JOGMODE_INCHING_MODULO :
		Tc2MC2JogMode	:=	Tc2_MC2.E_JogMode.MC_JOGMODE_INCHING_MODULO;
		Tco_TO_Tc2MC2_JogMode	:= TRUE;
		
	ELSE
		Tco_TO_Tc2MC2_JogMode := FALSE;
END_CASE
END_FUNCTION
