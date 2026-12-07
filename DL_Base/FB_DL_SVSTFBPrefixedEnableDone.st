(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SVSTFBPrefixedEnableDone
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/SionVerhoef/twincat-st ｜ 原 POU FB_PrefixedEnableDone ｜ License MIT
 *                         来源文件：tests/fixtures/positive/FB_PrefixedEnableDone.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-SVST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// X9 through an IEC direction prefix. Same defect as FB_EnableDone, spelled the way
// a large share of Beckhoff house styles spell it: the direction letter comes ahead
// of the type letter. X9 read this shape as clean for its whole first release --
// zero findings on a 1374-file project where 108 function blocks carried an Enable.
FUNCTION_BLOCK FB_PrefixedEnableDone
VAR_INPUT
    ibEnable : BOOL;                // X9 - Enable pairs with Valid, not Done
END_VAR
VAR_OUTPUT
    obDone : BOOL;
    obBusy : BOOL;
END_VAR
obBusy := ibEnable AND NOT obDone;

END_FUNCTION_BLOCK
