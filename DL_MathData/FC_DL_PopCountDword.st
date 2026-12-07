(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PopCountDword
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 32 位字中置 1 的位数（population count / Hamming 重量）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开算法 Hamming weight（R. Hamming 1950 差错控制编码的
 *                         公开描述）；此处为逐位扫描实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 仅 SHL/AND/比较
 * 接口约定 (Contract)   : 入 DWORD，出 0..32
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 32 位字中置 1 的位数（population count / Hamming 重量）
// [IN   ] dwVal              : DWORD ｜ 原文无注
// [RET  ] <return>           : INT
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_PopCountDword(dwVal := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PopCountDword : INT
VAR_INPUT
    dwVal : DWORD;
END_VAR
VAR
    i : INT;
    n : INT;
END_VAR

n := 0;
FOR i := 0 TO 31 DO
    IF (dwVal AND SHL(DWORD#16#00000001, i)) <> DWORD#16#00000000 THEN
        n := n + 1;
    END_IF;
END_FOR;

FC_DL_PopCountDword := n;
END_FUNCTION
