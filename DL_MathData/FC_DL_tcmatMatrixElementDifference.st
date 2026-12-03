(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixElementDifference
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_ElementDifference ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Matrix/Matrix_ElementDifference.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
//Res := Minuend - Subtrahend
FUNCTION Matrix_ElementDifference : BOOL
VAR_IN_OUT CONSTANT
	Minuend : Matrix;
	Subtrahend : Matrix;
END_VAR
VAR_IN_OUT
	Res : Matrix;
END_VAR
VAR
	I : UINT;
END_VAR
IF NOT(Minuend.IsEqualSize(Res)) OR Minuend.IsEmpty THEN
	Matrix_ElementDifference := FALSE;
	RETURN;
END_IF

IF NOT(Subtrahend.IsEqualSize(Res)) OR Subtrahend.IsEmpty THEN
	Matrix_ElementDifference := FALSE;
	RETURN;
END_IF

Matrix_ElementDifference := TRUE;

FOR I := 0 TO Res.Length - 1 DO
	Res.SetI(I,Minuend.GetI(I)-Subtrahend.GetI(I));
END_FOR
END_FUNCTION
