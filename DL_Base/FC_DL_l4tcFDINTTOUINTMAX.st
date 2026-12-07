(*==============================================================================
 * 组件名称 (Component)  : FC_DL_l4tcFDINTTOUINTMAX
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/mbc-engineering/log4TC ｜ 原 POU F_DINT_TO_UINT_MAX ｜ License Apache-2.0
 *                         来源文件：source/TwinCat_Lib/log4tc/log4tc/mbc_Log4TC/POUs/Utils/F_DINT_TO_UINT_MAX.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-l4tc
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
FUNCTION INTERNAL F_DINT_TO_UINT_MAX : UINT
VAR_INPUT
	nValue			: DINT;
	nMaxValue		: UINT;
END_VAR
IF nValue < 0 THEN
	F_DINT_TO_UINT_MAX := 0;
ELSIF nValue > nMaxValue THEN
	F_DINT_TO_UINT_MAX := nMaxValue;
ELSE
	F_DINT_TO_UINT_MAX := DINT_TO_UINT(nValue);
END_IF

END_FUNCTION
