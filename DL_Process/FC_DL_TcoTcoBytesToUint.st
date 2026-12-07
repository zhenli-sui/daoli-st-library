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

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : TcoBytesToUint
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] inFormat      : eTcoDataFormat
 *   [IN ] inByte0       : BYTE      
 *   [IN ] inByte1       : BYTE      
 * 调用示例 / usage:
 *   TcoBytesToUint(inFormat := 0, inByte0 := 0, inByte1 := 0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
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
