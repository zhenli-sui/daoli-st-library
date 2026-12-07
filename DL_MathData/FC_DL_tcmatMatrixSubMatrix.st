(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixSubMatrix
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_SubMatrix ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Matrix/Matrix_SubMatrix.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_SubMatrix : Bool
VAR_IN_OUT CONSTANT
	M_Super : Matrix;
END_VAR
VAR_IN_OUT
	M_Sub : Matrix;
END_VAR
VAR_INPUT
	RowStart : UINT;
	RowCount : UINT;
	ColStart : UINT;
	ColCount : UINT;
END_VAR


VAR
	Ri : UINT;
	Ci : UINT;
END_VAR
IF RowStart + RowCount > M_Super.Rows OR ColStart + ColCount > M_Super.Cols THEN
	Matrix_SubMatrix := FALSE;
	RETURN;
END_IF
IF M_Sub.Rows <> RowCount  OR M_Sub.Cols <> ColCount THEN
	Matrix_SubMatrix := FALSE;
	RETURN;
END_IF

Matrix_SubMatrix := TRUE;

IF RowCount = 0 OR ColCount = 0 THEN
	RETURN;//valid to get a zero-len matrix as the result, but indexing below will cause a pagefault due to creating 32k+ warning messages for invalid access
END_IF

FOR Ri := 0 TO RowCount-1 DO
	FOR Ci := 0 TO ColCount-1 DO
		M_Sub.SetRC(Ri,Ci,M_Super.GetRC(RowStart+Ri,ColStart+Ci));
	END_FOR
END_FOR
END_FUNCTION
