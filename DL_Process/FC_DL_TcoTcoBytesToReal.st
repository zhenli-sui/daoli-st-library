(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcoTcoBytesToReal
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU TcoBytesToReal ｜ License MIT
 *                         来源文件：src/TcoUtilities/src/XAE/XAE/TcoUtilities/POUs/Conversions/FromBytes/TcoBytesToReal.TcPOU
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

FUNCTION TcoBytesToReal : REAL
VAR_INPUT
    inFormat : eTcoDataFormat;
    inByte0 : BYTE;
    inByte1 : BYTE;
    inByte2 : BYTE;
    inByte3 : BYTE;
END_VAR
VAR
    _b0 : BYTE;
    _b1 : BYTE;
    _b2 : BYTE;
    _b3 : BYTE;

    _w0 : WORD;
    _w1 : WORD;

    _Sign : DINT;
    _Exponent : DINT;
    _Fraction : REAL;
    _retval : LREAL;
END_VAR
IF inFormat = eTcoDataFormat.LittleEndian THEN
    _b0 := inByte3;
    _b1 := inByte2;
    _b2 := inByte1;
    _b3 := inByte0;
ELSIF inFormat = eTcoDataFormat.BigEndian THEN
    _b0 := inByte0;
    _b1 := inByte1;
    _b2 := inByte2;
    _b3 := inByte3;
END_IF

IF _b0 = 0 AND _b1 = 0 AND _b2 = 0 AND _b3 = 0 THEN
    TcoBytesToReal := 0;
    return;
END_IF

_w0 := 256 * _b0 + _b1;
_w1 := 256 * _b2 + _b3;

_Sign := SHR(_w0, 15);
_Exponent := SHR(SHL(_w0, 1), 8);
_Fraction := ANY_TO_REAL((SHR(SHL(_w0, 9), 9) * 65536) + _w1) / 8388608;
_retval := LREAL_TO_REAL(EXPT(-1, _Sign) * EXPT(2, _Exponent - 127) * (_Fraction + 1.0));

IF (_retval <= -EXPT(2, 128)) OR (_retval >= EXPT(2, 128)) THEN
    _retval := 0;
END_IF

TcoBytesToReal := _retval;

END_FUNCTION
