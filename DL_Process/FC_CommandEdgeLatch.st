(*==============================================================================
 * 组件名称 (Component)  : FC_CommandEdgeLatch
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   使能下命令上升沿锁存；件内回写边沿历史与锁存。失能时锁存与边沿历史同时清零，重新使能不会误触发。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bCmdIn         : BOOL                   命令输入
//   bEnable        : BOOL                   使能
//   bPrevCmd       : BOOL                   上周期命令（件内更新）
//   bLatched       : BOOL                   锁存输出（件内更新）
// 计算口径 / formula: 使能下命令上升沿置锁存；失能即清零并复位边沿历史
// 调用示例 / usage:
//   bOk := FC_CommandEdgeLatch(TRUE, TRUE, bPrevCmd, bLatched);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_CommandEdgeLatch : BOOL
VAR_INPUT
    bCmdIn : BOOL;   // 命令输入
    bEnable : BOOL;   // 使能
END_VAR
VAR_IN_OUT
    bPrevCmd : BOOL;   // 上周期命令（件内更新）
    bLatched : BOOL;   // 锁存输出（件内更新）
END_VAR
    IF NOT bEnable THEN
        bLatched := FALSE;
        bPrevCmd := FALSE;
    ELSIF bCmdIn AND (NOT bPrevCmd) THEN
        bLatched := TRUE;
    END_IF;
    bPrevCmd := bCmdIn;
    FC_CommandEdgeLatch := bLatched;
END_FUNCTION
