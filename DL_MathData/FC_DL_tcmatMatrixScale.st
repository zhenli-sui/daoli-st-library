(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixScale
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_Scale ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Matrix/Matrix_Scale.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_Scale : BOOL
VAR_IN_OUT
	M : Matrix;
END_VAR
VAR_INPUT
	Scalar : LREAL;
END_VAR

VAR
	I : UINT;
END_VAR
Matrix_Scale := TRUE;

IF M.IsEmpty THEN
	RETURN;
END_IF

FOR I := 0 TO M.Length-1 DO
	M.SetI(I,Scalar * M.GetI(I));
END_FOR
END_FUNCTION
