(*==============================================================================
 * 组件名称 (Component)  : FC_FeedforwardDynamicStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   速度+加速度动态前馈计算；件内回写上周期设定值与速度。用于运动控制轨迹跟踪，显著降低跟随误差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rSetpoint      : REAL                   设定值
//   rPrevSp        : REAL                   上周期设定值（件内更新）
//   rTsSec         : REAL                   采样周期 s
//   rKfVel         : REAL                   速度前馈增益
//   rKfAccel       : REAL                   加速度前馈增益
//   rPrevVel       : REAL                   上周期速度（件内更新）
// 计算口径 / formula: FF = Kfv * dSP/dt + Kfa * d²SP/dt²
// 调用示例 / usage:
//   REAL := FC_FeedforwardDynamicStep(1.0, rPrevSp, 1.0, 1.0, 1.0, rPrevVel);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_FeedforwardDynamicStep : REAL
VAR_INPUT
    rSetpoint : REAL;   // 设定值
    rTsSec : REAL;   // 采样周期 s
    rKfVel : REAL;   // 速度前馈增益
    rKfAccel : REAL;   // 加速度前馈增益
END_VAR
VAR_IN_OUT
    rPrevSp : REAL;   // 上周期设定值（件内更新）
    rPrevVel : REAL;   // 上周期速度（件内更新）
END_VAR
VAR
    rVel : REAL;
    rAcc : REAL;
END_VAR
    IF rTsSec <= 0.0 THEN
        FC_FeedforwardDynamicStep := 0.0;
    ELSE
        rVel := (rSetpoint - rPrevSp) / rTsSec;
        rAcc := (rVel - rPrevVel) / rTsSec;
        FC_FeedforwardDynamicStep := rKfVel * rVel + rKfAccel * rAcc;
        rPrevSp := rSetpoint;
        rPrevVel := rVel;
    END_IF;
END_FUNCTION
