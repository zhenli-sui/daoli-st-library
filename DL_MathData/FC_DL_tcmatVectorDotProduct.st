(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatVectorDotProduct
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Vector_DotProduct ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Vector/Vector_DotProduct.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Vector_DotProduct : BOOL
VAR_IN_OUT CONSTANT
	A : Matrix;
	B : Matrix;
END_VAR
VAR_OUTPUT
	Res : LREAL;
END_VAR
VAR
	Sum : LREAL;
	I : UINT;
END_VAR
IF NOT(A.IsVector) OR NOT(B.IsVector) OR A.Length <> B.Length OR A.IsEmpty THEN
	Vector_DotProduct := FALSE;
	Res := 0;
	RETURN;
END_IF

Vector_DotProduct := TRUE;

Sum := 0;
FOR I := 0 TO A.Length-1 DO
	Sum := Sum + A.GetI(I)*B.GetI(I);
END_FOR
Res := SUM;
END_FUNCTION
