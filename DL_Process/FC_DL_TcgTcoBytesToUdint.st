(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcgTcoBytesToUdint
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/TcOpenGroup/TcOpen ｜ 原 POU TcoBytesToUdint ｜ License MIT
 *                         来源文件：src/TcoUtilities/src/XAE/XAE/TcoUtilities/POUs/Conversions/FromBytes/TcoBytesToUdint.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(1) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Tcg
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
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] inFormat           : eTcoDataFormat ｜ 原文无注
// [IN   ] inByte0            : BYTE ｜ 原文无注
// [IN   ] inByte1            : BYTE ｜ 原文无注
// [IN   ] inByte2            : BYTE ｜ 原文无注
// [IN   ] inByte3            : BYTE ｜ 原文无注
// [RET  ] <return>           : UDINT
// 依据 / source: 上游文档 https://github.com/TcOpenGroup/TcOpen（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := TcoBytesToUdint(inFormat := 0, inByte0 := 16#01, inByte1 := 16#01, inByte2 := 16#01, inByte3 := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION TcoBytesToUdint : UDINT
VAR_INPUT
	inFormat : eTcoDataFormat;
    inByte0: BYTE;
    inByte1: BYTE;
    inByte2: BYTE;
    inByte3: BYTE;
END_VAR
VAR
    _b0: BYTE;
	_b1: BYTE;
	_b2: BYTE;
    _b3: BYTE;
	_tmpDWORD : DWORD;
END_VAR
IF inFormat=eTcoDataFormat.LittleEndian THEN
	_b0 := inByte3;
	_b1 := inByte2;	
	_b2 := inByte1;
	_b3 := inByte0;	
ELSIF inFormat=eTcoDataFormat.BigEndian THEN
	_b0 := inByte0;
	_b1 := inByte1;	
	_b2 := inByte2;
	_b3 := inByte3;	
END_IF

_tmpDWORD := _b0;
_tmpDWORD := SHL(_tmpDWORD,8);
_tmpDWORD := _tmpDWORD + _b1;
_tmpDWORD := SHL(_tmpDWORD,8);
_tmpDWORD := _tmpDWORD + _b2;
_tmpDWORD := SHL(_tmpDWORD,8);
_tmpDWORD := _tmpDWORD + _b3;

TcoBytesToUdint := DWORD_TO_UDINT(_tmpDWORD);

END_FUNCTION
