(*==============================================================================
 * 组件名称 (Component)  : FC_PidDerivativeOnPvStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   仅对 PV 求导的微分项计算；设定值阶跃不会引起微分冲击，是工业 PID 的推荐做法。件内回写上周期 PV 与微分输出。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rPv            : REAL                   本周期测量值
//   rPrevPv        : REAL                   上周期测量值（件内更新）
//   rPrevD         : REAL                   上周期微分输出（件内更新）
//   rKd            : REAL                   微分增益
//   rTsSec         : REAL                   采样周期 s
//   rAlpha         : REAL                   滤波系数 0..1
// 计算口径 / formula: D = -Kd * dPV/dt，一阶滤波
// 调用示例 / usage:
//   REAL := FC_PidDerivativeOnPvStep(1.0, rPrevPv, rPrevD, 1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PidDerivativeOnPvStep : REAL
VAR_INPUT
    rPv : REAL;   // 本周期测量值
    rKd : REAL;   // 微分增益
    rTsSec : REAL;   // 采样周期 s
    rAlpha : REAL;   // 滤波系数 0..1
END_VAR
VAR_IN_OUT
    rPrevPv : REAL;   // 上周期测量值（件内更新）
    rPrevD : REAL;   // 上周期微分输出（件内更新）
END_VAR
VAR
    rD0 : REAL;
END_VAR
    IF rTsSec <= 0.0 THEN
        FC_PidDerivativeOnPvStep := 0.0;
    ELSE
        rD0 := -rKd * (rPv - rPrevPv) / rTsSec;
        FC_PidDerivativeOnPvStep := rAlpha * rD0 + (1.0 - rAlpha) * rPrevD;
        rPrevPv := rPv;
        rPrevD := FC_PidDerivativeOnPvStep;
    END_IF;
END_FUNCTION
