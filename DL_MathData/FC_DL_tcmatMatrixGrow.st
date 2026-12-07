(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixGrow
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_Grow ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Matrix/Matrix_Grow.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_Grow : Bool
VAR_IN_OUT CONSTANT
	M_From : Matrix;
END_VAR
VAR_IN_OUT
	M_To : Matrix;
END_VAR
VAR_INPUT
	Row : UINT;
	Col : UINT;
	DiagVal : LREAL;
	RowVal : LREAL;
	ColVal : LREAL;
END_VAR


VAR
	Ri : UINT;
	Ci : UINT;
END_VAR
IF M_From.Rows <> M_To.Rows-1 THEN
	Matrix_Grow := FALSE;
	RETURN;
END_IF
IF M_From.Cols <> M_To.Cols-1 THEN
	Matrix_Grow := FALSE;
	RETURN;
END_IF

IF Row < 0 OR Row > M_From.Rows THEN
	Matrix_Grow := FALSE;
	RETURN;
END_IF

IF Col < 0 OR Col > M_From.Cols THEN
	Matrix_Grow := FALSE;
	RETURN;
END_IF

Matrix_Grow := TRUE;

//loop backwards to avoid possible overwriting the input if the same matrix is both inputs.
//in order to ensure the final decrement breaks the loop condition the final valid value must be 1, not zero. So just offset all indexes by 1...
FOR Ri := 0 TO M_To.Rows-1 DO
	FOR Ci := 0 TO M_To.Cols-1 DO
		IF Ri = Row AND Ci = Col THEN
			M_To.SetRC(Ri,Ci,DiagVal);
		ELSIF Ri = Row THEN
			M_To.SetRC(Ri,Ci,RowVal);
		ELSIF Ci = Col THEN
			M_To.SetRC(Ri,Ci,ColVal);
		ELSE
			//note that if Ri or Ci is their lowest value (1), then the BOOL condition must be false because 0 cannot be greater than any UINT.
			//This guarantees that the lowest RC indexes are zero.
			M_To.SetRC(Ri,Ci,M_From.GetRC(Ri - BOOL_TO_UINT((Ri)>Row),Ci - BOOL_TO_UINT((Ci)>Col)));
		END_IF
	END_FOR
END_FOR

END_FUNCTION
