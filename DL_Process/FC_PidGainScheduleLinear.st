(*==============================================================================
 * 组件名称 (Component)  : FC_PidGainScheduleLinear
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   线性增益调度；两点重合返回 G1，区间外取端点增益（不外推）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rParam         : REAL                   调度变量（如工况负荷）
//   rP1            : REAL                   调度点 1
//   rG1            : REAL                   点 1 增益
//   rP2            : REAL                   调度点 2
//   rG2            : REAL                   点 2 增益
// 计算口径 / formula: G = G1 + (p-P1)*(G2-G1)/(P2-P1)，区间外钳位
// 调用示例 / usage:
//   REAL := FC_PidGainScheduleLinear(1.0, 1.0, 1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PidGainScheduleLinear : REAL
VAR_INPUT
    rParam : REAL;   // 调度变量（如工况负荷）
    rP1 : REAL;   // 调度点 1
    rG1 : REAL;   // 点 1 增益
    rP2 : REAL;   // 调度点 2
    rG2 : REAL;   // 点 2 增益
END_VAR
    IF ABS(rP2 - rP1) < 1.0E-9 THEN
        FC_PidGainScheduleLinear := rG1;
    ELSIF rParam <= rP1 THEN
        FC_PidGainScheduleLinear := rG1;
    ELSIF rParam >= rP2 THEN
        FC_PidGainScheduleLinear := rG2;
    ELSE
        FC_PidGainScheduleLinear := rG1 + (rParam - rP1) * (rG2 - rG1) / (rP2 - rP1);
    END_IF;
END_FUNCTION
