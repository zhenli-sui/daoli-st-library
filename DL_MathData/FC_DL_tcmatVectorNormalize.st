(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatVectorNormalize
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Vector_Normalize ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Vector/Vector_Normalize.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Vector_Normalize : BOOL
VAR_IN_OUT CONSTANT
	In : Matrix;
END_VAR
VAR_IN_OUT
	Res : Matrix;
END_VAR
VAR
	Mag : LREAL;
	I : UINT;
END_VAR
IF NOT(IN.IsVector) OR NOT(Res.IsVector) OR IN.IsEmpty OR IN.Length <> Res.Length THEN
	Vector_Normalize := FALSE;
	RETURN;
END_IF

IF NOT(Vector_Magnitude(In,Res=>Mag)) THEN
	Vector_Normalize := FALSE;
	RETURN;
END_IF

//dont use copy because vectors might be in different orientations
FOR I:= 0 TO Res.Length-1 DO
	Res.SetI(I,In.GetI(I)*Mag);
END_FOR
END_FUNCTION
