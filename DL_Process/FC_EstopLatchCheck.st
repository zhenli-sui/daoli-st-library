(*==============================================================================
 * 组件名称 (Component)  : FC_EstopLatchCheck
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   急停锁存与手动复位判断；件内回写锁存。复位边沿在回路未恢复时无效，杜绝带故障强行复位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bEstopNcClosed : BOOL                   急停回路 NC 触点闭合（正常为真）
//   bResetEdge     : BOOL                   手动复位边沿
//   bLatchedFault  : BOOL                   故障锁存（件内更新）
// 计算口径 / formula: 回路断开立即锁存；仅在回路已闭合且有复位边沿时才解锁
// 调用示例 / usage:
//   bOk := FC_EstopLatchCheck(TRUE, TRUE, bLatchedFault);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_EstopLatchCheck : BOOL
VAR_INPUT
    bEstopNcClosed : BOOL;   // 急停回路 NC 触点闭合（正常为真）
    bResetEdge : BOOL;   // 手动复位边沿
END_VAR
VAR_IN_OUT
    bLatchedFault : BOOL;   // 故障锁存（件内更新）
END_VAR
    IF NOT bEstopNcClosed THEN
        bLatchedFault := TRUE;
    ELSIF bResetEdge AND bEstopNcClosed THEN
        bLatchedFault := FALSE;
    END_IF;
    FC_EstopLatchCheck := bLatchedFault;
END_FUNCTION
