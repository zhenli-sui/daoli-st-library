(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTc2MC2TOTcoSetPositionMode
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU Tc2MC2_TO_Tco_SetPositionMode ｜ License MIT
 *                         来源文件：src/TcoDrivesBeckhoff/src/XaeTcoDrivesBeckhoff/TcoDrivesBeckhoff/POUs/Conversions/Tc2MC2_TO_Tco_SetPositionMode.TcPOU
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

FUNCTION INTERNAL Tc2MC2_TO_Tco_SetPositionMode : BOOL
VAR_INPUT
    Tc2MC2SetPositionMode : BOOL;
END_VAR
VAR_IN_OUT
    TcoSetPositionMode : eSetPositionMode;
END_VAR
IF Tc2MC2SetPositionMode THEN
    TcoSetPositionMode := eSetPositionMode.Absolute;
    Tc2MC2_TO_Tco_SetPositionMode := TRUE;
ELSE
    TcoSetPositionMode := eSetPositionMode.Relative;
    Tc2MC2_TO_Tco_SetPositionMode := TRUE;
END_IF
END_FUNCTION
