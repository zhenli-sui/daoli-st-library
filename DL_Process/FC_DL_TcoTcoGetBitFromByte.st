(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTcoGetBitFromByte
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU TcoGetBitFromByte ｜ License MIT
 *                         来源文件：src/TcoUtilities/src/XAE/XAE/TcoUtilities/POUs/TcoGetBitFromByte.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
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
