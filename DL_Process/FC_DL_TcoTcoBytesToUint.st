(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTcoBytesToUint
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU TcoBytesToUint ｜ License MIT
 *                         来源文件：src/TcoUtilities/src/XAE/XAE/TcoUtilities/POUs/Conversions/FromBytes/TcoBytesToUint.TcPOU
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

FUNCTION TcoBytesToUint : UINT
VAR_INPUT
	inFormat : eTcoDataFormat;
    inByte0: BYTE;
    inByte1: BYTE;
END_VAR
VAR
    _b0: BYTE;
	_b1: BYTE;
	_tmpWORD : WORD;
END_VAR
IF inFormat=eTcoDataFormat.LittleEndian THEN
	_b0 := inByte1;
	_b1 := inByte0;	
ELSIF inFormat=eTcoDataFormat.BigEndian THEN
	_b0 := inByte0;
	_b1 := inByte1;	
END_IF


_tmpWORD:=_b0;
_tmpWORD:=SHL(_tmpWORD,8);
_tmpWORD:=_tmpWORD+_b1;

TcoBytesToUint := WORD_TO_UINT(_tmpWORD);

END_FUNCTION
