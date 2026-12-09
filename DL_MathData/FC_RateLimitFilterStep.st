(*==============================================================================
 * 组件名称 (Component)  : FC_RateLimitFilterStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   非对称升降速率限幅滤波单步计算；上升与下降速率独立设定，用于防止阀门/变频器指令突变。采样周期非正时直通。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rTarget        : REAL                   目标值
//   rPrevOut       : REAL                   上周期输出
//   rTsSec         : REAL                   采样周期 s
//   rMaxRisePerSec : REAL                   最大上升速率 /s
//   rMaxFallPerSec : REAL                   最大下降速率 /s
// 计算口径 / formula: delta = clamp(target - prev, -maxFall*Ts, +maxRise*Ts)
// 调用示例 / usage:
//   REAL := FC_RateLimitFilterStep(1.0, 1.0, 1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_RateLimitFilterStep : REAL
VAR_INPUT
    rTarget : REAL;   // 目标值
    rPrevOut : REAL;   // 上周期输出
    rTsSec : REAL;   // 采样周期 s
    rMaxRisePerSec : REAL;   // 最大上升速率 /s
    rMaxFallPerSec : REAL;   // 最大下降速率 /s
END_VAR
VAR
    rDelta : REAL;
    rMaxUp : REAL;
    rMaxDn : REAL;
END_VAR
    IF rTsSec <= 0.0 THEN
        FC_RateLimitFilterStep := rTarget;
    ELSE
        rDelta := rTarget - rPrevOut;
        rMaxUp := rMaxRisePerSec * rTsSec;
        rMaxDn := rMaxFallPerSec * rTsSec;
        IF rDelta > rMaxUp THEN
            rDelta := rMaxUp;
        ELSIF rDelta < -rMaxDn THEN
            rDelta := -rMaxDn;
        END_IF;
        FC_RateLimitFilterStep := rPrevOut + rDelta;
    END_IF;
END_FUNCTION
