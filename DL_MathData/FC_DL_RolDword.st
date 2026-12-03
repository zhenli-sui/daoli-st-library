(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RolDword
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 32 位循环左移（barrel rotate left），n 归一化到 0..31
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开定义 circular shift / barrel rotate（计算机算术通用定义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 有内建 ROL，此处以 SHL/SHR 组合实现以保平台无关；
 *                         TwinCAT / 汇川 取模语义一致
 * 接口约定 (Contract)   : n 任意整数按 MOD 32 归一；k=0 走直通分支，避免 32-0 次移位
 *                         的未定义行为
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 32 位循环左移（barrel rotate left），n 归一化到 0..31
// [IN   ] dwVal              : DWORD ｜ 原文无注
// [IN   ] n                  : INT ｜ 原文无注
// [RET  ] <return>           : DWORD
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_RolDword(dwVal := 16#01, n := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RolDword : DWORD
VAR_INPUT
    dwVal : DWORD;
    n     : INT;
END_VAR
VAR
    k : INT;
END_VAR

k := n MOD 32;
IF k < 0 THEN
    k := k + 32;
END_IF;

IF k = 0 THEN
    FC_DL_RolDword := dwVal;
ELSE
    FC_DL_RolDword := SHL(dwVal, k) OR SHR(dwVal, 32 - k);
END_IF;
END_FUNCTION
