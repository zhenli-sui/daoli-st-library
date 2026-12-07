(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tcmatArray2DRows
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/BurksEngineering/TcMatrix ｜ 原 POU Array2D_Rows ｜ License MIT
 *                         来源文件：TcMatrix/TcMatrix/POUs/Functions/Arrays/Array2D_Rows.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcmat
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION Array2D_Rows : UINT
VAR_IN_OUT CONSTANT
	A : ARRAY[*,*] OF LREAL;
END_VAR
IF UPPER_BOUND(A,1) < LOWER_BOUND(A,1) THEN
	Array2D_Rows := 0;
ELSE
	Array2D_Rows := DINT_TO_UINT(UPPER_BOUND(A,1) - LOWER_BOUND(A,1) + 1);
END_IF
END_FUNCTION
