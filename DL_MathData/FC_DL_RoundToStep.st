(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RoundToStep
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 按给定步距取整（如 0.5 单位一档的设定值下发、栅格吸附）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开定义 round-to-multiple / quantization（数值量化通用算法）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 用 LREAL_TO_DINT（向零截断）+ 余量
 *                         判定实现四舍五入，避免各平台 FLOOR/TRUNC 负值语义差异
 * 接口约定 (Contract)   : step<=0 时 bErr=TRUE 并原值返回；±0.5 边界向远离零方向进
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 按给定步距取整（如 0.5 单位一档的设定值下发、栅格吸附）
// [IN   ] fVal               : LREAL ｜ 原文无注
// [IN   ] fStep              : LREAL ｜ 原文无注
// [OUT  ] bErr               : BOOL ｜ 原文无注
// [RET  ] <return>           : LREAL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_RoundToStep(fVal := 1.0, fStep := 1.0, bErr := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RoundToStep : LREAL
VAR_INPUT
    fVal  : LREAL;
    fStep : LREAL;
END_VAR
VAR_OUTPUT
    bErr : BOOL;
END_VAR
VAR
    q   : LREAL;
    n   : DINT;
    rem : LREAL;
END_VAR

bErr := FALSE;
IF fStep <= 0.0 THEN
    bErr := TRUE;
    FC_DL_RoundToStep := fVal;
    RETURN;
END_IF;

q := fVal / fStep;
n := LREAL_TO_DINT(q);          (* 向零截断 *)
rem := q - DINT_TO_LREAL(n);
IF rem >= 0.5 THEN
    n := n + 1;
ELSIF rem <= -0.5 THEN
    n := n - 1;
END_IF;

FC_DL_RoundToStep := DINT_TO_LREAL(n) * fStep;
END_FUNCTION
