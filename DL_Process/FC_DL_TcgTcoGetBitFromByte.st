(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcgTcoGetBitFromByte
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/TcOpenGroup/TcOpen ｜ 原 POU TcoGetBitFromByte ｜ License MIT
 *                         来源文件：src/TcoUtilities/src/XAE/XAE/TcoUtilities/POUs/TcoGetBitFromByte.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Tcg
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] inByteValue        : BYTE ｜ 原文无注
// [IN   ] inBit              : UINT ｜ 原文无注
// [RET  ] <return>           : BOOL
// 依据 / source: 上游文档 https://github.com/TcOpenGroup/TcOpen（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := TcoGetBitFromByte(inByteValue := 16#01, inBit := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION TcoGetBitFromByte : BOOL
VAR_INPUT
	inByteValue : BYTE;
	inBit : UINT;
END_VAR
TcoGetBitFromByte := FALSE;
CASE inBit OF
	0:	TcoGetBitFromByte := inByteValue.0;
	1:	TcoGetBitFromByte := inByteValue.1;
	2:	TcoGetBitFromByte := inByteValue.2;
	3:	TcoGetBitFromByte := inByteValue.3;
	4:	TcoGetBitFromByte := inByteValue.4;
	5:	TcoGetBitFromByte := inByteValue.5;
	6:	TcoGetBitFromByte := inByteValue.6;
	7:	TcoGetBitFromByte := inByteValue.7;
END_CASE

END_FUNCTION
