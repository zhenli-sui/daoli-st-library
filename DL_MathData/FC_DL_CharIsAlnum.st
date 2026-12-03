(*==============================================================================
 * 组件名称 : FC_DL_CharIsAlnum ｜ 子库 : DL_MathData ｜ v1.0.0 ｜ 2026-11-23
 * 平台     : CODESYS 3.5 / TwinCAT 3 / InoProShop / Machine Expert（纯 IEC，无厂商库）
 * 功能简介 : 判定 STRING(1) 单字符是否为字母或数字（'0'..'9' / 'A'..'Z' /
 *            'a'..'z'），直接以字符（ASCII 序）比较实现，不用库函数。
 * 契约     : 返回 TRUE = 字母或数字；输入 sChar 单字符，空串恒 FALSE；
 *            纯函数无状态、同输入同输出。
 * 开源溯源 : 来源 fisothemes/TwinCAT-Dynamic-String-Kit
 *            https://github.com/fisothemes/TwinCAT-Dynamic-String-Kit / MIT
 *            借鉴点：字符分类谓词语义，实现为本库 clean-room 重写。
 * 依赖     : 无 DL_ 内部依赖（本批自足实现）
 * 红线自检 : R1 零全局 R2 零%I/%Q R3 纯IEC R4 空串防御（区间外恒 FALSE）
 *            R5 双语注释 R6 N/A（无状态机） R7 N/A（无定时器实例）
 * 修订历史 : 2026-11-23 R78-B1 字符分类族模板派生首版
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] sChar              : STRING(1) ｜ 待判定单字符（空串恒 FALSE） / Single character to test (empty = FALSE)
// [RET  ] <return>           : BOOL
// 依据 / source: 上游文档 https://github.com/fisothemes/TwinCAT-Dynamic-String-Kit（参数语义以该文档为准）
// 调用示例 / usage:  r := FC_DL_CharIsAlnum(sChar := 'text');
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CharIsAlnum : BOOL
VAR_INPUT
    sChar : STRING(1);      // 待判定单字符（空串恒 FALSE） / Single character to test (empty = FALSE)
END_VAR
IF (sChar >= '0') AND (sChar <= '9') THEN
    FC_DL_CharIsAlnum := TRUE;      // 数字字符命中 / Digit hit
ELSIF ((sChar >= 'A') AND (sChar <= 'Z')) OR ((sChar >= 'a') AND (sChar <= 'z')) THEN
    FC_DL_CharIsAlnum := TRUE;      // 字母字符命中 / Letter hit
ELSE
    FC_DL_CharIsAlnum := FALSE;     // 空串或其他字符 / Empty string or other character
END_IF
END_FUNCTION
