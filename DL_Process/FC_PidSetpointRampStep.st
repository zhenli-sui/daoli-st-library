(*==============================================================================
 * 组件名称 (Component)  : FC_PidSetpointRampStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   设定值斜坡跟踪器；件内回写当前设定值。避免设定值阶跃引起执行机构冲击。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rTargetSp      : REAL                   目标设定值
//   rCurSp         : REAL                   当前设定值（件内更新）
//   rTsSec         : REAL                   采样周期 s
//   rRampRatePerSec : REAL                   斜坡速率 /s
// 计算口径 / formula: 每周期按 rampRate*Ts 向目标逼近，到位即停
// 调用示例 / usage:
//   REAL := FC_PidSetpointRampStep(1.0, rCurSp, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PidSetpointRampStep : REAL
VAR_INPUT
    rTargetSp : REAL;   // 目标设定值
    rTsSec : REAL;   // 采样周期 s
    rRampRatePerSec : REAL;   // 斜坡速率 /s
END_VAR
VAR_IN_OUT
    rCurSp : REAL;   // 当前设定值（件内更新）
END_VAR
VAR
    rStep : REAL;
    rDelta : REAL;
END_VAR
    IF rTsSec <= 0.0 THEN
        FC_PidSetpointRampStep := rTargetSp;
        rCurSp := rTargetSp;
    ELSE
        rStep := rRampRatePerSec * rTsSec;
        rDelta := rTargetSp - rCurSp;
        IF rDelta > rStep THEN
            rCurSp := rCurSp + rStep;
        ELSIF rDelta < -rStep THEN
            rCurSp := rCurSp - rStep;
        ELSE
            rCurSp := rTargetSp;
        END_IF;
        FC_PidSetpointRampStep := rCurSp;
    END_IF;
END_FUNCTION
