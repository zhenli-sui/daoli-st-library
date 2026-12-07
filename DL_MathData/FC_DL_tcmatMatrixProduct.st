(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixProduct
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_Product ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Matrix/Matrix_Product.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_Product : Bool
VAR_IN_OUT CONSTANT
	A : Matrix;//left side matrix
	B : Matrix;//right side matrix
END_VAR
VAR_IN_OUT
	Res : Matrix;//must not be the same source as M_L or M_R
END_VAR
VAR
	Ri : UINT;
	Ci : UINT;
	I : UINT;
	Sum : LREAL;
END_VAR
IF NOT(Matrix_CanMult(A,B)) THEN
	Matrix_Product := FALSE;
	RETURN;
END_IF

IF A.Rows <> Res.Rows OR B.Cols <> Res.Cols THEN
	Matrix_Product := FALSE;
	RETURN;
END_IF

Matrix_Product := TRUE;

FOR Ri := 0 TO Res.Rows-1 DO
	FOR Ci := 0 TO Res.Cols-1 DO
		Sum := 0;
		FOR I := 0 TO A.Cols-1 DO
			Sum := Sum + A.GetRC(Ri,I) * B.GetRC(I,Ci);
		END_FOR
		Res.SetRC(Ri,Ci,Sum);
	END_FOR
END_FOR
END_FUNCTION
