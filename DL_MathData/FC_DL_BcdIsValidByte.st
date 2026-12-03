(*==============================================================================
 * 组件名称 : FC_DL_BcdIsValidByte ｜ 子库 : DL_MathData ｜ v1.0.0 ｜ 2026-11-23
 * 平台     : CODESYS 3.5 / TwinCAT 3 / InoProShop / Machine Expert（纯 IEC，无厂商库）
 * 功能简介 : 判定字节是否为合法两位 BCD 编码：高 / 低半字节均须 <= 9
 *            （0x0A..0x0F 非法）。纯位运算实现，不用库函数。
 * 契约     : 返回 TRUE = 合法 BCD 字节（00..99 的 BCD 形）；输入 byVal
 *            任意字节；纯函数无状态、同输入同输出。
 * 依赖     : 无 DL_ 内部依赖（本批自足实现）
 * 红线自检 : R1 零全局 R2 零%I/%Q R3 纯IEC R4 半字节越 9 拒收
 *            R5 双语注释 R6 N/A（无状态机） R7 N/A（无定时器实例）
 * 修订历史 : 2026-11-23 R78-B1 BCD 校验与算术族模板派生首版
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] byVal              : BYTE ｜ 待判定字节 / Byte to be validated
// [RET  ] <return>           : BOOL
// 调用示例 / usage:  r := FC_DL_BcdIsValidByte(byVal := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BcdIsValidByte : BOOL
VAR_INPUT
    byVal : BYTE;       // 待判定字节 / Byte to be validated
END_VAR
IF ((byVal AND 16#0F) > 16#09) OR (SHR(byVal, 4) > 16#09) THEN
    FC_DL_BcdIsValidByte := FALSE;      // 任一半字节 > 9：非法 BCD / Any nibble > 9: invalid BCD
ELSE
    FC_DL_BcdIsValidByte := TRUE;       // 高低半字节均 <= 9：合法 / Both nibbles <= 9: valid
END_IF
END_FUNCTION
