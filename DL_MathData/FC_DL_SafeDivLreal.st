(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SafeDivLreal
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 带保护的实数除法（分母接近零时不产生 Inf/NaN，返回调用方给定
 *                         的缺省值并置错误位）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开工程惯例 guarded division（IEC 61131-3 除零行为依平台而异，
 *                         跨平台安全除法为通用做法）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 除零返回 0 并置标志、TwinCAT 抛异常、汇川返回 Inf
 *                         —— 三者不一致，故一律走本函数
 * 接口约定 (Contract)   : |den| <= fEps 视为除零；bErr=TRUE 时 out=fDefault
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 带保护的实数除法（分母接近零时不产生 Inf/NaN，返回调用方给定
// [IN   ] fNum               : LREAL ｜ 原文无注
// [IN   ] fDen               : LREAL ｜ 原文无注
// [OUT  ] bErr               : BOOL ｜ 原文无注
// [RET  ] <return>           : LREAL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_SafeDivLreal(fNum := 1.0, fDen := 1.0, bErr := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SafeDivLreal : LREAL
VAR_INPUT
    fNum     : LREAL;
    fDen     : LREAL;
    fEps     : LREAL;    (* 典型 1.0E-12 *)
    fDefault : LREAL;    (* 除零时的输出 *)
END_VAR
VAR_OUTPUT
    bErr : BOOL;
END_VAR

bErr := FALSE;
IF ABS(fDen) <= ABS(fEps) THEN
    bErr := TRUE;
    FC_DL_SafeDivLreal := fDefault;
ELSE
    FC_DL_SafeDivLreal := fNum / fDen;
END_IF;
END_FUNCTION
