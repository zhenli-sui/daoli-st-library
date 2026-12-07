(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AxcFConvLinAnaOutp
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU F_ConvLinAnaOutp ｜ License MIT
 *                         来源文件：Examples/HeatPumpTestBenchControl/HeatPumpTestBenchControl/HeatPumpTestBenchControl/POUs/Write/F_ConvLinAnaOutp.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE ST_OutputVar :
STRUCT

(*
nVarOutput = (fVar-fParaC)/fParaM)
*)	

	nVarOutput AT %Q*	:INT;	//Output to terminal
	fVal				:REAL;	//Output value as REAL/FLOAT/SINGLE
	
	fParaMaxOutp		:REAL	:= 10;			//slope of linear conversion -> 10V, 32767 bit (INT16)
	nParaMaxInt			:INT	:= 32767;	
	fParaC				:REAL	:= 0;			//offset of linear conversion
	
	fParaMaxVal			:REAL;	//Maximum value of output (e.g. 10V, 20mA)
	fParaMinVal			:REAL;	//Minimum value of output (e.g. 0V, 4mA)
	
END_STRUCT
END_TYPE

FUNCTION F_ConvLinAnaOutp : ST_OutputVar
VAR_INPUT
	stOutput	:	ST_OutputVar;
END_VAR
VAR
END_VAR
//nVarOutput = (fVar-fParaC)/fParaM)
stOutput.nVarOutput	:=	REAL_TO_INT((stOutput.fVal - stOutput.fParaC)*stOutput.fParaMaxOutp/stOutput.nParaMaxInt);

//assign output
F_ConvLinAnaOutp	:=	stOutput;
END_FUNCTION
