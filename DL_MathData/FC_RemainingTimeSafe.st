(*==============================================================================
 * 组件名称 (Component)  : FC_RemainingTimeSafe
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   安全计算剩余时间；超时返回 T#0ms 而非负值，负输入同样归零。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 TIME
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   tElapsed       : TIME                   已用时间
//   tDuration      : TIME                   总时长
// 计算口径 / formula: 剩余 = max(0, duration - elapsed)
// 调用示例 / usage:
//   TIME := FC_RemainingTimeSafe(T#1S, T#1S);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_RemainingTimeSafe : TIME
VAR_INPUT
    tElapsed : TIME;   // 已用时间
    tDuration : TIME;   // 总时长
END_VAR
VAR
    diE : DINT;
    diD : DINT;
END_VAR
    diE := TIME_TO_DINT(tElapsed);
    diD := TIME_TO_DINT(tDuration);
    IF (diE < 0) OR (diD < 0) THEN
        FC_RemainingTimeSafe := T#0ms;
    ELSIF diE >= diD THEN
        FC_RemainingTimeSafe := T#0ms;
    ELSE
        FC_RemainingTimeSafe := DINT_TO_TIME(diD - diE);
    END_IF;
END_FUNCTION
