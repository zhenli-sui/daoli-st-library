(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsLesson23ProcessGain
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU Lesson23ProcessGain ｜ License Apache-2.0
 *                         来源文件：examples/control/05-experiments-identification-and-validation/23-step-response-identificat
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] InitialInput       : LREAL ｜ 原文无注
// [IN   ] FinalInput         : LREAL ｜ 原文无注
// [IN   ] InitialOutput      : LREAL ｜ 原文无注
// [IN   ] FinalOutput        : LREAL ｜ 原文无注
// [OUT  ] ENO                : BOOL ｜ 原文无注
// [RET  ] <return>           : LREAL
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := Lesson23ProcessGain(InitialInput := 1.0, FinalInput := 1.0, InitialOutput := 1.0, FinalOutput := 1.0, ENO := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION Lesson23ProcessGain : LREAL
VAR_INPUT
    InitialInput : LREAL;
    FinalInput : LREAL;
    InitialOutput : LREAL;
    FinalOutput : LREAL;
END_VAR
VAR_OUTPUT
    ENO : BOOL;
END_VAR
IF FinalInput = InitialInput THEN
    ENO := FALSE;
    Lesson23ProcessGain := LREAL#0.0;
ELSE
    Lesson23ProcessGain := (FinalOutput - InitialOutput)
        / (FinalInput - InitialInput);
END_IF;

END_FUNCTION
