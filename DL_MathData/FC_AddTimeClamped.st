(*==============================================================================
 * 组件名称 (Component)  : FC_AddTimeClamped
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   防溢出钳位时间加法；任一操作数为负返回 T#0ms，和超上限钳位。TIME 在多数平台以 ms 存 DINT，约 24.8 
 *   天是硬上限。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 TIME
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   tA             : TIME                   加数 A
//   tB             : TIME                   加数 B
// 计算口径 / formula: 和超 DINT 上限时钳位到 2147483647 ms（约 24.8 天）
// 调用示例 / usage:
//   TIME := FC_AddTimeClamped(T#1S, T#1S);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_AddTimeClamped : TIME
VAR_INPUT
    tA : TIME;   // 加数 A
    tB : TIME;   // 加数 B
END_VAR
VAR
    diA : DINT;
    diB : DINT;
END_VAR
    diA := TIME_TO_DINT(tA);
    diB := TIME_TO_DINT(tB);
    IF (diA < 0) OR (diB < 0) THEN
        FC_AddTimeClamped := T#0ms;
    ELSIF diA > 2147483647 - diB THEN
        FC_AddTimeClamped := DINT_TO_TIME(2147483647);
    ELSE
        FC_AddTimeClamped := DINT_TO_TIME(diA + diB);
    END_IF;
END_FUNCTION
