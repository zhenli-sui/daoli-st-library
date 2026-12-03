(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixShrink
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_Shrink ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Matrix/Matrix_Shrink.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_Shrink : Bool
VAR_IN_OUT CONSTANT
	M_From : Matrix;
END_VAR
VAR_IN_OUT
	M_To : Matrix;
END_VAR
VAR_INPUT
	Row : UINT;
	Col : UINT;
END_VAR


VAR
	Ri : UINT;
	Ci : UINT;
END_VAR
IF M_From.Length <= 1 THEN
	Matrix_Shrink := FALSE;
	RETURN;
END_IF

IF M_To.Rows <> MAX(1,M_From.Rows-1) OR M_To.Cols <> MAX(1,M_From.Cols-1) THEN
	Matrix_Shrink := FALSE;
	RETURN;
END_IF

IF Row >= M_From.Rows OR Col >= M_From.Cols THEN
	Matrix_Shrink := FALSE;
	RETURN;
END_IF

Matrix_Shrink := TRUE;

FOR Ri := 0 TO M_To.Rows-1 DO
	FOR Ci := 0 TO M_To.Cols-1 DO
		M_To.SetRC(Ri,Ci,M_From.GetRC(Ri + BOOL_TO_UINT(Ri >= Row AND M_From.Rows <> M_To.Rows),Ci + BOOL_TO_UINT(Ci >= Col AND M_From.Cols <> M_To.Cols)));
	END_FOR
END_FOR
END_FUNCTION
