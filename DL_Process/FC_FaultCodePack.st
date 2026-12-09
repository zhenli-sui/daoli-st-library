(*==============================================================================
 * 组件名称 (Component)  : FC_FaultCodePack
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   打包故障类别与故障码；类别占高 16 位，编号占低 16 位。位运算走 DWORD 中转（RuSTy 的 SHL/SHR 只
 *   接 ANY_BIT，不接 UDINT）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 UDINT
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   wCategory      : WORD                   故障类别
//   wCode          : WORD                   故障编号
// 计算口径 / formula: fault = category<<16 | code
// 调用示例 / usage:
//   UDINT := FC_FaultCodePack(16#01, 16#01);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_FaultCodePack : UDINT
VAR_INPUT
    wCategory : WORD;   // 故障类别
    wCode : WORD;   // 故障编号
END_VAR
VAR
    dwV : DWORD;
END_VAR
    dwV := SHL(WORD_TO_DWORD(wCategory), 16) OR WORD_TO_DWORD(wCode);
    FC_FaultCodePack := DWORD_TO_UDINT(dwV);
END_FUNCTION
