(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatArray2DToMatrix
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Array2D_To_Matrix ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Arrays/Array2D_To_Matrix.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Array2D_To_Matrix : BOOL
VAR_IN_OUT CONSTANT
	A : ARRAY[*,*] OF LREAL;//source matrix for element copy operation
END_VAR
VAR_IN_OUT
	M : Matrix;//destination matrix for element copy operation
END_VAR
VAR
	Ri : UINT;
	Ci : UINT;
	R0 : UINT;
	C0 : UINT;
END_VAR
//check for bad references and size agreement
IF NOT(Matrix_SameSizeAs_Array2D(A,M)) THEN
	Array2D_To_Matrix := FALSE;
	RETURN;
END_IF
Array2D_To_Matrix := TRUE;

R0 := DINT_TO_UINT(LOWER_BOUND(A,1));
C0 := DINT_TO_UINT(LOWER_BOUND(A,2));

IF M.IsEmpty THEN
	RETURN;//do not start loop when empty
END_IF

FOR Ri := 0 TO M.Rows-1 DO
	FOR Ci := 0 TO M.Cols-1 DO
		M.SetRC(Ri,Ci,A[R0+Ri,C0+Ci]);
	END_FOR
END_FOR
END_FUNCTION
