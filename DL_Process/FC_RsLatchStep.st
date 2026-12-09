(*==============================================================================
 * 组件名称 (Component)  : FC_RsLatchStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   置位优先 RS 锁存器单步；用于报警锁存（置位优先保证报警不被复位掩盖）。件内回写状态。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bSet1          : BOOL                   置位（优先）
//   bReset         : BOOL                   复位
//   bQ             : BOOL                   锁存输出（件内更新）
// 计算口径 / formula: 置位优先：S 与 R 同时为真时输出 TRUE
// 调用示例 / usage:
//   bOk := FC_RsLatchStep(TRUE, TRUE, bQ);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_RsLatchStep : BOOL
VAR_INPUT
    bSet1 : BOOL;   // 置位（优先）
    bReset : BOOL;   // 复位
END_VAR
VAR_IN_OUT
    bQ : BOOL;   // 锁存输出（件内更新）
END_VAR
    IF bSet1 THEN
        bQ := TRUE;
    ELSIF bReset THEN
        bQ := FALSE;
    END_IF;
    FC_RsLatchStep := bQ;
END_FUNCTION
