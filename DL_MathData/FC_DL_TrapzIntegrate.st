(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrapzIntegrate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 等距样本梯形法积分（累计流量、能耗、面积求取）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开数值方法 trapezoidal rule（Newton-Cotes 一阶公式）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 纯 LREAL 运算
 * 接口约定 (Contract)   : n<2 返回 0（单点无法成梯形）；fDx<=0 时 bErr=FALSE 但结果
 *                         为 0，调用方应自检步距
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 等距样本梯形法积分（累计流量、能耗、面积求取）
// [IN   ] pY                 : ARRAY[0..255] OF LREAL ｜ 原文无注
// [IN   ] n                  : INT ｜ 原文无注
// [IN   ] fDx                : LREAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [RET  ] <return>           : LREAL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_TrapzIntegrate(pY := aRef, n := 1, fDx := 1.0, bValid := TRUE);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TrapzIntegrate : LREAL
VAR_INPUT
    pY  : ARRAY[0..255] OF LREAL;
    n   : INT;
    fDx : LREAL;
END_VAR
VAR_OUTPUT
    bValid : BOOL;
END_VAR
VAR
    i : INT;
    s : LREAL;
END_VAR

bValid := FALSE;
s := 0.0;
IF n > 256 THEN
    n := 256;
END_IF;

IF (n >= 2) AND (fDx > 0.0) THEN
    FOR i := 0 TO n - 2 DO
        s := s + (pY[i] + pY[i + 1]) * 0.5;
    END_FOR;
    s := s * fDx;
    bValid := TRUE;
END_IF;

FC_DL_TrapzIntegrate := s;
END_FUNCTION
