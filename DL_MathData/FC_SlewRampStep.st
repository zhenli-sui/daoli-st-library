(*==============================================================================
 * 组件名称 (Component)  : FC_SlewRampStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   斜坡发生器单步计算（加速度制式）；到达目标即停，不会超调。加速度与减速度可分别设定。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rSetpoint      : REAL                   目标设定
//   rPrevOut       : REAL                   上周期输出
//   rTsSec         : REAL                   采样周期 s
//   rAccelRate     : REAL                   加速度 /s²
//   rDecelRate     : REAL                   减速度 /s²
// 计算口径 / formula: step = rate*Ts²；|delta|<=step 时到位，否则按方向推进 step
// 调用示例 / usage:
//   REAL := FC_SlewRampStep(1.0, 1.0, 1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_SlewRampStep : REAL
VAR_INPUT
    rSetpoint : REAL;   // 目标设定
    rPrevOut : REAL;   // 上周期输出
    rTsSec : REAL;   // 采样周期 s
    rAccelRate : REAL;   // 加速度 /s²
    rDecelRate : REAL;   // 减速度 /s²
END_VAR
VAR
    rDelta : REAL;
    rStep : REAL;
END_VAR
    IF rTsSec <= 0.0 THEN
        FC_SlewRampStep := rSetpoint;
    ELSE
        rDelta := rSetpoint - rPrevOut;
        IF rDelta >= 0.0 THEN
            rStep := rAccelRate * rTsSec * rTsSec;
        ELSE
            rStep := rDecelRate * rTsSec * rTsSec;
        END_IF;
        IF ABS(rDelta) <= rStep THEN
            FC_SlewRampStep := rSetpoint;
        ELSIF rDelta > 0.0 THEN
            FC_SlewRampStep := rPrevOut + rStep;
        ELSE
            FC_SlewRampStep := rPrevOut - rStep;
        END_IF;
    END_IF;
END_FUNCTION
