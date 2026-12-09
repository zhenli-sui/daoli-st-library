(*==============================================================================
 * 组件名称 (Component)  : FC_AlarmClearMaskedDword
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   按掩码清除可复位报警；掩码为 1 的位被清零，不可复位报警由调用方不置入掩码来保护。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 DWORD
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   dwFlags        : DWORD                  报警字
//   dwClearMask    : DWORD                  清除掩码
// 计算口径 / formula: flags AND NOT mask
// 调用示例 / usage:
//   DWORD := FC_AlarmClearMaskedDword(16#01, 16#01);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_AlarmClearMaskedDword : DWORD
VAR_INPUT
    dwFlags : DWORD;   // 报警字
    dwClearMask : DWORD;   // 清除掩码
END_VAR
    FC_AlarmClearMaskedDword := dwFlags AND (NOT dwClearMask);
END_FUNCTION
