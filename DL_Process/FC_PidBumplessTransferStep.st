(*==============================================================================
 * 组件名称 (Component)  : FC_PidBumplessTransferStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   手/自动无扰切换偏置计算；切自动瞬间把手动与自动的差锁存为偏置，使输出连续不跳变。切回手动时偏置清零。件内回写模式与偏置。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rManualOut     : REAL                   手动输出
//   rAutoOut       : REAL                   自动输出
//   bAutoMode      : BOOL                   TRUE=自动模式
//   bPrevAuto      : BOOL                   上周期模式（件内更新）
//   rBias          : REAL                   偏置量（件内更新）
// 计算口径 / formula: 手→自动瞬间锁存偏置 = manual - auto；自动期间偏置保持
// 调用示例 / usage:
//   REAL := FC_PidBumplessTransferStep(1.0, 1.0, TRUE, bPrevAuto, rBias);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_PidBumplessTransferStep : REAL
VAR_INPUT
    rManualOut : REAL;   // 手动输出
    rAutoOut : REAL;   // 自动输出
    bAutoMode : BOOL;   // TRUE=自动模式
END_VAR
VAR_IN_OUT
    bPrevAuto : BOOL;   // 上周期模式（件内更新）
    rBias : REAL;   // 偏置量（件内更新）
END_VAR
    IF bAutoMode AND (NOT bPrevAuto) THEN
        rBias := rManualOut - rAutoOut;
    ELSIF NOT bAutoMode THEN
        rBias := 0.0;
    END_IF;
    bPrevAuto := bAutoMode;
    IF bAutoMode THEN
        FC_PidBumplessTransferStep := rAutoOut + rBias;
    ELSE
        FC_PidBumplessTransferStep := rManualOut;
    END_IF;
END_FUNCTION
