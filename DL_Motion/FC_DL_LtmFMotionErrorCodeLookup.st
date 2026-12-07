(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LtmFMotionErrorCodeLookup
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/pcdshub/lcls-twincat-motion ｜ 原 POU F_MotionErrorCodeLookup ｜ License BSD-3-CLAUSE
 *                         来源文件：lcls-twincat-motion/Library/POUs/Motion/Utils/F_MotionErrorCodeLookup.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(1) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Ltm
 * 免责 (Notice)         : 版权归上游作者，按 BSD-3-CLAUSE 条款使用
 *============================================================================*)
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_LCLSMotionError :
(
    ABORTED := 16#7900,
    UNSAFE := 16#7901,
    INVALID := 16#7902,
    MCS2_FAULT := 16#7903,
    TEST := 16#FFFF
) UDINT;
END_TYPE
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nErrorId           : UDINT ｜ 原文无注
// [RET  ] <return>           : STRING
// 依据 / source: 上游文档 https://github.com/pcdshub/lcls-twincat-motion（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := F_MotionErrorCodeLookup(nErrorId := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION F_MotionErrorCodeLookup : STRING
VAR_INPUT
    nErrorId: UDINT;
END_VAR
VAR
    msg: STRING;
END_VAR
CASE nErrorId OF
    // Common NC errors
    16#4221: msg:='Requested set velocity is not allowed';
    16#4222: msg:='Requested set position is not allowed';
    16#4223: msg:='No enable for controller and/or feed';
    16#4225: msg:='Drive not ready during axis start';
    16#4260: msg:='Drive disabled';
    16#42A0: msg:='Coupled axis error';
    16#4357: msg:='Negative limit hit';
    16#4358: msg:='Positive limit hit';
    16#4395: msg:='Set velocity not allowed';
    16#4466: msg:='Invalid I/O data for more than n continuous NC cycles (encoder)';
    16#4467: msg:='Encoder error: invalid actual position data';
    16#4550: msg:='Stall: position lag monitoring error';
    16#4650: msg:='Drive hardware not ready to operate';
    16#4655: msg:='Invalid IO data';
    16#4B07: msg:='Timeout axis function block after 6 seconds';
    16#4FFF: msg:='Unknown NC error (not in manual)';

    // Custom error definitions
    E_LCLSMotionError.ABORTED: msg:='Aborted move request with active move in progress';
    E_LCLSMotionError.UNSAFE: msg:='Position state unsafe';
    E_LCLSMotionError.INVALID: msg:='Position state invalid';
    E_LCLSMotionError.MCS2_FAULT: msg:='MCS2 drive fault, NC did not latch';
    E_LCLSMotionError.TEST: msg:='Fake testing error';

    // Fallbacks
    0: msg:='';
    ELSE
        msg:='Contact PCDS to add new message';
END_CASE
F_MotionErrorCodeLookup := msg;
END_FUNCTION
