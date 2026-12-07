(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixToArray2D
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_To_Array2D ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Arrays/Matrix_To_Array2D.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_To_Array2D : BOOL
VAR_IN_OUT
	A : ARRAY[*,*] OF LREAL;//destination matrix for element copy operation
END_VAR
VAR_IN_OUT CONSTANT
	M : Matrix;//source matrix for element copy operation
END_VAR
VAR
	Ri : UINT;
	Ci : UINT;
	R0 : UINT;
	C0 : UINT;
END_VAR
//check for bad references and size agreement
IF NOT(Matrix_SameSizeAs_Array2D(A,M)) THEN
	Matrix_To_Array2D := FALSE;
	RETURN;
END_IF
Matrix_To_Array2D := TRUE;

R0 := DINT_TO_UINT(LOWER_BOUND(A,1));
C0 := DINT_TO_UINT(LOWER_BOUND(A,2));

IF M.IsEmpty THEN
	RETURN;//do not start loop when empty
END_IF

FOR Ri := 0 TO M.Rows-1 DO
	FOR Ci := 0 TO M.Cols-1 DO
		A[R0+Ri,C0+Ci] := M.GetRC(Ri,Ci);
	END_FOR
END_FOR
END_FUNCTION
