(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AxcFNTCSens
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU F_NTCSens ｜ License MIT
 *                         来源文件：Examples/HeatPumpTestBenchControl/HeatPumpTestBenchControl/HeatPumpTestBenchControl/POUs/Read/F_NTCSens.TcPOU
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

FUNCTION F_NTCSens : ST_InputVar
VAR_INPUT
	stInput	:	ST_InputVar;
	pIntTab	:	POINTER TO ARRAY[1..40,1..2] OF REAL;	//pointer to interpolation table
END_VAR
VAR
	IntTab		:	ARRAY[1..40,1..2] OF REAL;
	i			:	INT	:= 1;
	nIntElem	:	REAL;
	nLeftInd	:	INT;
	nRightInd	:	INT;
	bFound		:	BOOL	:=	FALSE;	//flag if left and right element were found
END_VAR
IntTab		:=	pIntTab^; //get interpolation table
nIntElem	:=	DINT_TO_REAL(stInput.nVarInput);
//search left and right element in interpolation table
(*
negative temperature coefficient -> table gradient is negative at all time
=> search for first element smaller than the interpolation element
*)
FOR i:=1 TO 40 DO
	IF NOT bFound THEN	
		IF (IntTab[i,1] <= nIntElem) THEN
			nRightInd	:= i;
			nLeftInd	:= i-1;
			bFound	:=	TRUE;
		END_IF
	END_IF
END_FOR

IF (NOT bFound) OR (nLeftInd < 1) THEN	//check for valid range
	stInput.bValid	:=	FALSE;	//value could not be found in interpolation table
ELSE	//perform interpolation
	stInput.fVal	:=	IntTab[nLeftInd,2] + ((nIntElem - IntTab[nLeftInd,1])/(IntTab[nRightInd,1] - IntTab[nLeftInd,1])) * (IntTab[nRightInd,2] - IntTab[nLeftInd,2]);
END_IF

IF stInput.bSensErr THEN	//check if sensor value is valid
	stInput.bValid	:=	FALSE;
END_IF

//output
F_NTCSens	:= stInput;
END_FUNCTION
