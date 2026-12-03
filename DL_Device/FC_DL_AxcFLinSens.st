(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AxcFLinSens
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU F_LinSens ｜ License MIT
 *                         来源文件：Examples/HeatPumpTestBenchControl/HeatPumpTestBenchControl/HeatPumpTestBenchControl/POUs/Read/F_LinSens.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE ST_InputVar :
STRUCT
	(*
fVar = nVarInput*fParaM + fParaC

fParaMinVal<=fVal<=fParaMaxVal
	*)	
	
	//Raw input from terminal
	nVarInput	AT %I*	:DINT; 		//Integer input from terminal
	bSensErr	AT %I*	:BOOL;		//Sensor error bit
	
	//Physical value
	fVal				:REAL;		//Input value as REAL/FLOAT/SINGLE
	
	//Linear conversion factors
	fParaM				:REAL; 		//slope of linear conversion
	fParaC				:REAL;		//offset of linear conversion
	
	//Physical limits
	fParaMaxVal			:REAL;		//Maximum physical value
	fParaMinVal			:REAL;		//Minimum physical value
	
	bValid				:BOOL	:=	TRUE;	//Indicator if fVal is valid
	
END_STRUCT
END_TYPE

FUNCTION F_LinSens	:	ST_InputVar
VAR_INPUT
	stInput	:	ST_InputVar;
END_VAR
VAR
END_VAR
stInput.fVal	:=	stInput.fParaM * DINT_TO_REAL(stInput.nVarInput) + stInput.fParaC; //linear conversion

IF stInput.bSensErr THEN
	stInput.bValid	:=	FALSE;
END_IF

//check if value is valid
IF (stInput.fVal > stInput.fParaMaxVal) OR (stInput.fVal < stInput.fParaMinVal) THEN
	stInput.bValid	:=	FALSE;
END_IF

F_LinSens	:=	stInput;	//return
END_FUNCTION
