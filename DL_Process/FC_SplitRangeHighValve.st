(*==============================================================================
 * 组件名称 (Component)  : FC_SplitRangeHighValve
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   分程控制高段映射；与低段件配合实现一指令驱动两阀的分程调节。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rCtrlCmd       : REAL                   控制指令 0..1
//   rHighMin       : REAL                   高段起始点
//   rHighMax       : REAL                   高段终止点
// 计算口径 / formula: 高段区间内线性映射到 0..1，区间外钳位
// 调用示例 / usage:
//   REAL := FC_SplitRangeHighValve(1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_SplitRangeHighValve : REAL
VAR_INPUT
    rCtrlCmd : REAL;   // 控制指令 0..1
    rHighMin : REAL;   // 高段起始点
    rHighMax : REAL;   // 高段终止点
END_VAR
    IF ABS(rHighMax - rHighMin) < 1.0E-9 THEN
        FC_SplitRangeHighValve := 0.0;
    ELSIF rCtrlCmd <= rHighMin THEN
        FC_SplitRangeHighValve := 0.0;
    ELSIF rCtrlCmd >= rHighMax THEN
        FC_SplitRangeHighValve := 1.0;
    ELSE
        FC_SplitRangeHighValve := (rCtrlCmd - rHighMin) / (rHighMax - rHighMin);
    END_IF;
END_FUNCTION
