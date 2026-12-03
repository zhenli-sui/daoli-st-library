(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixDeterminateSquare
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_DeterminateSquare ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Matrix/Matrix_DeterminateSquare.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_DeterminateSquare : BOOL
VAR_IN_OUT CONSTANT
	M : Matrix;
END_VAR
VAR_OUTPUT
	Res : LREAL;
END_VAR
VAR
	Sum : LREAL;
	Sign : LREAL;
	SubMatrix : ShrunkMatrixAccessor;
	
	Ci : UINT;
END_VAR
IF NOT(M.IsSquare) OR M.IsEmpty THEN
	Matrix_DeterminateSquare := FALSE;
	Res := 0;
	RETURN;
END_IF

Matrix_DeterminateSquare := TRUE;

IF M.Length = 1 THEN
	Res := M.GetRC(0,0);
ELSE
	Sum := 0;
	FOR Ci := 0 TO M.Cols-1 DO
		Sign := ((UINT_TO_INT(Ci)+1) MOD 2)*2 -1;//even columns are positive, odd columns are negative
		SubMatrix := M.GetShrunkMatrixAccessor(0,Ci);
		Sum := Sum + Sign * M.GetRC(0,Ci) * SubMatrix.GetDeterminant();//direct recursion is not accessible, but this should work
	END_FOR
	Res := Sum;
END_IF


END_FUNCTION
