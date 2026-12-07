(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TcoNFLogic
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/Inxton/TcOpen ｜ 原 POU NF_Logic ｜ License MIT
 *                         来源文件：src/TcoApplicationExamples/XaeAppExamples/PlcAppExamples/POUs/NonFrameworkUse/NF_Logic.TcPOU
 * 装配说明 (Assembly)   : TwinCAT POU 的声明段 + 实现体 + 所需 DUT(0 个) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；过滤掉 TwinCAT 专有构造
 *                         （IMPLEMENTS/EXTENDS/PROPERTY/METHOD/ACTION/PROGRAM）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tcpou
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK NF_Logic
VAR
	_piston : TcoPneumatics.TcoCylinder(NF_MAIN.Context);
	_signals : ARRAY[0..3] OF BOOL;
END_VAR

_piston.Service();

_piston(inoAtHomePos:= _signals[0], inoAtWorkPos:= _signals[1], inoToHomePos:= _signals[2], inoToWorkPos:=_signals[3]);

END_FUNCTION_BLOCK
