(*==============================================================================
 * 组件名称 (Component)  : FC_PidVelocityDeltaStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   增量式 PID 单步输出增量；件内滑动更新三级偏差历史。输出是增量，由调用方累加到执行机构，天然无积分饱和问题。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rSp            : REAL                   设定值
//   rPv            : REAL                   测量值
//   rKp            : REAL                   比例增益
//   rTiSec         : REAL                   积分时间 s
//   rTdSec         : REAL                   微分时间 s
//   rTsSec         : REAL                   采样周期 s
//   rErr0          : REAL                   本周期偏差（件内更新）
//   rErr1          : REAL                   上周期偏差（件内更新）
//   rErr2          : REAL                   上上周期偏差（件内更新）
// 计算口径 / formula: Δu = Kp(e0-e1) + Ki*e0 + Kd(e0-2e1+e2)
// 调用示例 / usage:
//   REAL := FC_PidVelocityDeltaStep(1.0, 1.0, 1.0, 1.0, 1.0, 1.0, rErr0, rErr1, rErr2);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PidVelocityDeltaStep : REAL
VAR_INPUT
    rSp : REAL;   // 设定值
    rPv : REAL;   // 测量值
    rKp : REAL;   // 比例增益
    rTiSec : REAL;   // 积分时间 s
    rTdSec : REAL;   // 微分时间 s
    rTsSec : REAL;   // 采样周期 s
END_VAR
VAR_IN_OUT
    rErr0 : REAL;   // 本周期偏差（件内更新）
    rErr1 : REAL;   // 上周期偏差（件内更新）
    rErr2 : REAL;   // 上上周期偏差（件内更新）
END_VAR
VAR
    rE0 : REAL;
    rKi : REAL;
    rKd : REAL;
    rDelta : REAL;
END_VAR
    IF rTsSec <= 0.0 THEN
        FC_PidVelocityDeltaStep := 0.0;
    ELSE
        rE0 := rSp - rPv;
        IF rTiSec > 0.0 THEN
            rKi := rKp * rTsSec / rTiSec;
        ELSE
            rKi := 0.0;
        END_IF;
        IF rTdSec > 0.0 THEN
            rKd := rKp * rTdSec / rTsSec;
        ELSE
            rKd := 0.0;
        END_IF;
        rDelta := rKp * (rE0 - rErr1) + rKi * rE0 + rKd * (rE0 - 2.0 * rErr1 + rErr2);
        FC_PidVelocityDeltaStep := rDelta;
        rErr2 := rErr1;
        rErr1 := rE0;
    END_IF;
END_FUNCTION
