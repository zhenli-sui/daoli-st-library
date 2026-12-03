(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AxcFBRoomControlUnit
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/RWTH-EBC/AixOCAT ｜ 原 POU FB_RoomControlUnit ｜ License MIT
 *                         来源文件：Examples/HeatSupplyCircle/HeatingSupplySystem/ProgrammHalle/POUs/Components/FB_RoomControlUnit.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK FB_RoomControlUnit
VAR_INPUT
	fOffsetTemp :	REAL;
END_VAR
VAR_OUTPUT
	fPos		:	REAL;	//-100% - +100%
	bButton		:	BOOL;	//Button pressed?
	fTemp		:	REAL;	//Temperature
END_VAR
VAR
	nPosRaw		AT	%I*	:	INT;
	bButtonRaw	AT	%I*	:	BOOL;
	nTempRaw	AT	%I*	:	INT;
END_VAR
VAR CONSTANT
	fVal	:	REAL	:=	327.67;	//percentage to int
END_VAR
//TODO: Check which integer value corresponds to which position
bButton	:=	bButtonRaw;
fPos	:=	nPosRaw/fVal;
fTemp	:=	INT_TO_REAL(nTempRaw)/10 + fOffsetTemp;
END_FUNCTION_BLOCK
