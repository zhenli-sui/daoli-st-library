(*==============================================================================
 * 组件名称 (Component)  : FC_PidOverrideSwitch
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   保护超驰输出切换；超驰优先级高于常规调节，用于安全联锁接管。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bOverrideActive : BOOL                   超驰激活
//   rOverrideOut   : REAL                   超驰输出
//   rNormalOut     : REAL                   正常输出
// 计算口径 / formula: 超驰激活时无条件接管输出
// 调用示例 / usage:
//   REAL := FC_PidOverrideSwitch(TRUE, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PidOverrideSwitch : REAL
VAR_INPUT
    bOverrideActive : BOOL;   // 超驰激活
    rOverrideOut : REAL;   // 超驰输出
    rNormalOut : REAL;   // 正常输出
END_VAR
    IF bOverrideActive THEN
        FC_PidOverrideSwitch := rOverrideOut;
    ELSE
        FC_PidOverrideSwitch := rNormalOut;
    END_IF;
END_FUNCTION
