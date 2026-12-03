(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NibbleSwapByte
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 单字节高低半字节交换（BCD 字节反序、数码管位序重排常用）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开定义 nibble swap（十六进制半字节重排的通用位运算描述）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 仅 SHL/SHR/OR/AND
 * 接口约定 (Contract)   : 纯函数，无副作用；b = 16#AB → 16#BA
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 单字节高低半字节交换（BCD 字节反序、数码管位序重排常用）
// [IN   ] bVal               : BYTE ｜ 原文无注
// [RET  ] <return>           : BYTE
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_NibbleSwapByte(bVal := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_NibbleSwapByte : BYTE
VAR_INPUT
    bVal : BYTE;
END_VAR
VAR
    wTmp : WORD;
END_VAR

wTmp := BYTE_TO_WORD(bVal);
FC_DL_NibbleSwapByte := WORD_TO_BYTE(
    SHL(wTmp AND WORD#16#000F, 4) OR SHR(wTmp AND WORD#16#00F0, 4));
END_FUNCTION
