(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixTransposeSquare
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_TransposeSquare ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Matrix/Matrix_TransposeSquare.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_TransposeSquare : BOOL
VAR_IN_OUT
	M : Matrix;
END_VAR
VAR
	Ri : UINT;
	Ci : UINT;
	Temp : LREAL;
END_VAR
IF NOT(M.IsSquare) OR M.isempty THEN
	Matrix_TransposeSquare := FALSE;
	RETURN;
END_IF

Matrix_TransposeSquare := TRUE;

IF M.Length <= 1 THEN
	RETURN;
END_IF

FOR Ri := 0 TO M.Rows-2 DO
	FOR Ci := Ri+1 TO M.Cols-1 DO
		M.SwapRC(Ri,Ci,Ci,Ri);
	END_FOR
END_FOR
END_FUNCTION
