(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ComplexSqrt
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 复数主值平方根（分支切割沿负实轴），用于传递函数极点粗算与
 *                         特征值开方
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开数学公式 sqrt(z)=sqrt((|z|+Re)/2) ± j·sqrt((|z|-Re)/2)
 *                         （复数分析标准分支公式）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 依赖 shim COMPLEX DUT 与 IEC 标准
 *                         SQRT/MAX，bundle 编译
 * 接口约定 (Contract)   : |z|−Re 理论上恒 ≥0，浮点误差可能出微负 → 用 MAX(0,·) 钳位，
 *                         避免 SQRT 得 NaN；im 符号决定虚部符号（im=0 取正支）
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 复数主值平方根（分支切割沿负实轴），用于传递函数极点粗算与
// [IN   ] a                  : COMPLEX ｜ 原文无注
// [RET  ] <return>           : COMPLEX
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ComplexSqrt(a := 0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ComplexSqrt : COMPLEX
VAR_INPUT
    a : COMPLEX;
END_VAR
VAR
    rAbs : LREAL;
END_VAR

rAbs := SQRT(a.re * a.re + a.im * a.im);

FC_DL_ComplexSqrt.re := SQRT(MAX(0.0, (rAbs + a.re) * 0.5));
IF a.im < 0.0 THEN
    FC_DL_ComplexSqrt.im := -SQRT(MAX(0.0, (rAbs - a.re) * 0.5));
ELSE
    FC_DL_ComplexSqrt.im := SQRT(MAX(0.0, (rAbs - a.re) * 0.5));
END_IF;
END_FUNCTION
