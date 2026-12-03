(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTcoSetBitInByte
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU TcoSetBitInByte ｜ License MIT
 *                         来源文件：src/TcoUtilities/src/XAE/XAE/TcoUtilities/POUs/TcoSetBitInByte.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TcoSetBitInByte 
VAR_INPUT
	inBitValue : BOOL;
	inBit : UINT;
END_VAR
VAR_IN_OUT
	inoOut : BYTE;
END_VAR
CASE inBit OF
	0:	inoOut.0 := inBitValue;
	1:	inoOut.1 := inBitValue;
	2:	inoOut.2 := inBitValue;
	3:	inoOut.3 := inBitValue;
	4:	inoOut.4 := inBitValue;
	5:	inoOut.5 := inBitValue;
	6:	inoOut.6 := inBitValue;
	7:	inoOut.7 := inBitValue;
END_CASE

END_FUNCTION
