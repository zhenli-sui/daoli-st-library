(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixTranspose
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_Transpose ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Matrix/Matrix_Transpose.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_Transpose : Bool
VAR_IN_OUT CONSTANT
	M_From : Matrix;
END_VAR
VAR_IN_OUT
	M_To : Matrix;
END_VAR
VAR
	Ri : UINT;
	Ci : UINT;
END_VAR
IF M_From.Rows <> M_To.Cols OR M_From.Cols <> M_to.Rows THEN
	Matrix_Transpose := FALSE;
	RETURN;
END_IF

Matrix_Transpose := TRUE;

FOR Ri := 0 TO M_From.Rows-1 DO
	FOR Ci := 0 TO M_From.Cols-1 DO
		M_To.SetRC(Ci,Ri,M_From.GetRC(Ri,Ci));
	END_FOR
END_FOR
END_FUNCTION
