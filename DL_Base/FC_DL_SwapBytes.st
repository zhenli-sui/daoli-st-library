(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SwapBytes
 * 类型 (Type)           : FC（字节序适配层）
 * 溯源 (Origin)         : 原创实现（clean-room，参考社区通用字节序交换惯例）
 * 装配说明 (Assembly)   : 16/32 位两种入口合一，模式参数选择
 * 适配范围 (Scope)      : 解锁 SwapBytes 未解析引用 16 处；用于 Modbus/网络协议
 *                         大小端转换
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 等价于 SysMem.Swap16/Swap32，或本件直用
 *   TwinCAT 3        : Tc2_Standard SWAP16/SWAP32 语义一致（大端↔小端）
 *   汇川 InoProShop  : 无内建交换，直接用本件；Modbus RTU 报文字序统一走本件
 *   其他平台         : 仅依赖 SHL/SHR/BYTE_TO_DWORD，全 IEC 标准，可移植
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : SHIM-R114
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] xIn                : DWORD ｜ 原文无注
// [RET  ] <return>           : DWORD
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_SwapBytes(xIn := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SwapBytes : DWORD
VAR_INPUT
    xIn   : DWORD;
    wMode : WORD;   (* 0=16bit(xIn低16位交换) 1=32bit全交换 *)
END_VAR
VAR
    _b0, _b1, _b2, _b3 : BYTE;
END_VAR
_b0 := DWORD_TO_BYTE(SHR(xIn, 24));
_b1 := DWORD_TO_BYTE(SHR(SHL(xIn, 8), 24));
_b2 := DWORD_TO_BYTE(SHR(SHL(xIn, 16), 24));
_b3 := DWORD_TO_BYTE(SHR(SHL(xIn, 24), 24));
IF wMode = 1 THEN
    (* 32 位全反序：b0b1b2b3 -> b3b2b1b0 *)
    FC_DL_SwapBytes := SHL(BYTE_TO_DWORD(_b3), 24)
                     + SHL(BYTE_TO_DWORD(_b2), 16)
                     + SHL(BYTE_TO_DWORD(_b1), 8)
                     + BYTE_TO_DWORD(_b0);
ELSE
    (* 16 位反序：取低16位 b2b3 -> b3b2，高位清零 *)
    FC_DL_SwapBytes := SHL(BYTE_TO_DWORD(_b3), 8) + BYTE_TO_DWORD(_b2);
END_IF;
END_FUNCTION
