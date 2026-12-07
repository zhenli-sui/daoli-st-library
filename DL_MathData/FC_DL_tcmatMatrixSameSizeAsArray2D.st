(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixSameSizeAsArray2D
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_SameSizeAs_Array2D ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Arrays/Matrix_SameSizeAs_Array2D.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_SameSizeAs_Array2D : BOOL
VAR_IN_OUT CONSTANT
	A : ARRAY[*,*] OF LREAL;
	M : Matrix;
END_VAR
//check for size mismatch
Matrix_SameSizeAs_Array2D := Array2D_Rows(A) = M.Rows AND Array2D_Cols(A) = M.Cols;
END_FUNCTION
