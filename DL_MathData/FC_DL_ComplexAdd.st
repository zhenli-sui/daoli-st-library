(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ComplexAdd
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 复数加法 (a.re+b.re, a.im+b.im)，补齐复数基本四则运算族
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开数学定义 complex addition（复数代数标准定义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 依赖 shim COMPLEX DUT（re/im:LREAL），
 *                         编译单元须并入 DL_Base/GVL_DL_ShimTypes（bundle 模式）
 * 接口约定 (Contract)   : 无状态纯函数；溢出由 LREAL 双精度承载
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 复数加法 (a.re+b.re, a.im+b.im)，补齐复数基本四则运算族
// [IN   ] a                  : COMPLEX ｜ 原文无注
// [IN   ] b                  : COMPLEX ｜ 原文无注
// [RET  ] <return>           : COMPLEX
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ComplexAdd(a := 0, b := 0);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ComplexAdd : COMPLEX
VAR_INPUT
    a : COMPLEX;
    b : COMPLEX;
END_VAR

FC_DL_ComplexAdd.re := a.re + b.re;
FC_DL_ComplexAdd.im := a.im + b.im;
END_FUNCTION
