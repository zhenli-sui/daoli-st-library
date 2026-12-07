(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTcoUintToBytes
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU TcoUintToBytes ｜ License MIT
 *                         来源文件：src/TcoUtilities/src/XAE/XAE/TcoUtilities/POUs/Conversions/ToBytes/TcoUintToBytes.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(1 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE eTcoDataFormat :
(
	LittleEndian := 1,
	BigEndian := 2
);
END_TYPE

FUNCTION TcoUintToBytes 
VAR_INPUT
	inFormat : eTcoDataFormat;
	inValue : UINT;
END_VAR
VAR_IN_OUT
    outByte0: BYTE;
    outByte1: BYTE;
END_VAR
VAR
	_b0: BYTE;
	_b1: BYTE;

	_tmpUINT : UINT; 
END_VAR
_tmpUINT:=inValue;

_b1:=UDINT_TO_BYTE(_tmpUINT MOD 256);
_tmpUINT:=SHR(_tmpUINT,8);
_b0:=UDINT_TO_BYTE(_tmpUINT MOD 256);
_tmpUINT:=SHR(_tmpUINT,8);

IF inFormat=eTcoDataFormat.LittleEndian THEN
	outByte0 := _b1;
	outByte1 := _b0;	
ELSIF inFormat=eTcoDataFormat.BigEndian THEN
	outByte0 := _b0;
	outByte1 := _b1;	
END_IF
END_FUNCTION
