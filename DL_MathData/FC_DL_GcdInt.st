(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GcdInt
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 两整数最大公约数（欧几里得辗转相除），用于分度/齿数/脉冲比
 *                         约分（编码器倍率、齿轮比化简）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开算法 Euclidean algorithm（公元前 3 世纪《几何原本》，
 *                         标准数论算法）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 32 位整数 MOD，无平台依赖
 * 接口约定 (Contract)   : 入参取绝对值处理；任一为 0 时返回另一者的绝对值；两者皆 0
 *                         返回 0（调用方须判 0，避免后续除零）
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 两整数最大公约数（欧几里得辗转相除），用于分度/齿数/脉冲比
// [IN   ] a                  : DINT ｜ 原文无注
// [IN   ] b                  : DINT ｜ 原文无注
// [RET  ] <return>           : DINT
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_GcdInt(a := 1, b := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GcdInt : DINT
VAR_INPUT
    a : DINT;
    b : DINT;
END_VAR
VAR
    x : DINT;
    y : DINT;
    t : DINT;
END_VAR

x := ABS(a);
y := ABS(b);

WHILE y <> 0 DO
    t := x MOD y;
    x := y;
    y := t;
END_WHILE;

FC_DL_GcdInt := x;
END_FUNCTION
