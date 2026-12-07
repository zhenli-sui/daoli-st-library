(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CFSTSR
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/ControlForge-Systems/controlforge-structured-text ｜ 原 POU SR ｜ License MIT
 *                         来源文件：iec61131-definitions/SR.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-CFST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*
    SR - Set-Dominant Bistable (IEC 61131-3)

    Latching flip-flop where set (S1) has priority over reset (R).
    Q1 = TRUE when S1 is TRUE (regardless of R).
    Q1 = FALSE when R is TRUE and S1 is FALSE.
    Q1 holds state when both S1 and R are FALSE.

    Typical uses: start/run conditions, permissive latches.

    Example:
        RunLatch(S1 := StartCmd, R := StopCmd);
        Running := RunLatch.Q1;
        // Start always overrides stop
*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] S1                 : BOOL ｜ Set input - sets Q1 TRUE (dominant, priority)
// [IN   ] R                  : BOOL ｜ Reset input - resets Q1 FALSE (non-dominant)
// [OUT  ] Q1                 : BOOL ｜ Output - latched bistable state
// 依据 / source: 上游文档 https://github.com/ControlForge-Systems/controlforge-structured-text（参数语义以该文档为准）
// 调用示例 / usage:  SR(S1 := TRUE, R := TRUE);
//   输出 Q1 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK SR
VAR_INPUT
    S1 : BOOL;      // Set input - sets Q1 TRUE (dominant, priority)
    R : BOOL;       // Reset input - resets Q1 FALSE (non-dominant)
END_VAR
VAR_OUTPUT
    Q1 : BOOL;      // Output - latched bistable state
END_VAR

END_FUNCTION_BLOCK
