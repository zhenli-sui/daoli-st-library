(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OccFScaleLREAL
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/OpenCommissioning/OC_TwinCAT_Core ｜ 原 POU F_ScaleLREAL ｜ License BSD-3-Clause
 *                         来源文件：Common/Utils/F_ScaleLREAL.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Occ
 * 免责 (Notice)         : 版权归上游作者，按 BSD-3-Clause 条款使用
 *============================================================================*)
(*
 	The input value will be normalize scaled from the input range [fInputMin..fInputMax] to the output range [fOutputMin..fOutputMax].	
*)
FUNCTION F_ScaleLREAL : LREAL
VAR_INPUT
	fValue 		: LREAL; //Input value
	fInputMin 	: LREAL; //Input limit Min
	fInputMax 	: LREAL; //Input limit Max
	fOutputMin 	: LREAL; //Output limit Min
	fOutputMax 	: LREAL; //Output limit Max
END_VAR

VAR
	fNormalized : LREAL;
END_VAR

VAR_OUTPUT
	bError 		: BOOL;
END_VAR
bError := (fInputMin >= fInputMax) OR (fOutputMin >= fOutputMax);

IF bError THEN
	F_ScaleLREAL := 0.0;
	RETURN;
END_IF

IF fValue < fInputMin THEN
	fNormalized := 0.0;
ELSIF fValue > fInputMax THEN
	fNormalized := 1.0;
ELSE
	fNormalized := (fValue - fInputMin) / (fInputMax - fInputMin);
END_IF

F_ScaleLREAL := fNormalized * (fOutputMax - fOutputMin) + fOutputMin;


END_FUNCTION
