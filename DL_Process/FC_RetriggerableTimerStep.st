(*==============================================================================
 * 组件名称 (Component)  : FC_RetriggerableTimerStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   可重触发单稳态定时单步；件内回写剩余时间。触发期间持续重置，用于脉冲展宽与信号保持。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bTrig          : BOOL                   触发输入
//   tRem           : TIME                   剩余定时（件内更新）
//   tDuration      : TIME                   定时时长
//   tCycleTime     : TIME                   扫描周期
// 计算口径 / formula: 触发即重置剩余时间；剩余 > 0 期间输出 TRUE
// 调用示例 / usage:
//   bOk := FC_RetriggerableTimerStep(TRUE, tRem, T#1S, T#1S);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_RetriggerableTimerStep : BOOL
VAR_INPUT
    bTrig : BOOL;   // 触发输入
    tDuration : TIME;   // 定时时长
    tCycleTime : TIME;   // 扫描周期
END_VAR
VAR_IN_OUT
    tRem : TIME;   // 剩余定时（件内更新）
END_VAR
    IF bTrig THEN
        tRem := tDuration;
    ELSIF tRem > T#0ms THEN
        IF tRem > tCycleTime THEN
            tRem := tRem - tCycleTime;
        ELSE
            tRem := T#0ms;
        END_IF;
    END_IF;
    FC_RetriggerableTimerStep := tRem > T#0ms;
END_FUNCTION
