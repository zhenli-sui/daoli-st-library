(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatMatrixCanMult
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Matrix_CanMult ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Matrix/Matrix_CanMult.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Matrix_CanMult : Bool
VAR_IN_OUT CONSTANT
	M_L : Matrix;
	M_R : Matrix;
END_VAR
VAR
END_VAR
Matrix_CanMult := NOT(M_L.IsEmpty) AND NOT(M_R.IsEmpty) AND M_L.Cols = M_R.Rows;
END_FUNCTION
