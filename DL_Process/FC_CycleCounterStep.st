(*==============================================================================
 * 组件名称 (Component)  : FC_CycleCounterStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B6 通用设备与产线组件
 * 功能 (Function)       :
 *   生产周期计数累加；件内回写计数。计数封顶在 DINT 上限不翻转，复位优先于累加。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 DINT
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   bCycleDoneEdge : BOOL                   周期完成边沿
//   bReset         : BOOL                   复位
//   diTotalCnt     : DINT                   累计计数（件内更新）
// 计算口径 / formula: 复位清零；完成边沿加 1；封顶防溢出
// 调用示例 / usage:
//   DINT := FC_CycleCounterStep(TRUE, TRUE, diTotalCnt);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_CycleCounterStep : DINT
VAR_INPUT
    bCycleDoneEdge : BOOL;   // 周期完成边沿
    bReset : BOOL;   // 复位
END_VAR
VAR_IN_OUT
    diTotalCnt : DINT;   // 累计计数（件内更新）
END_VAR
    IF bReset THEN
        diTotalCnt := 0;
    ELSIF bCycleDoneEdge THEN
        IF diTotalCnt < 2147483647 THEN
            diTotalCnt := diTotalCnt + 1;
        END_IF;
    END_IF;
    FC_CycleCounterStep := diTotalCnt;
END_FUNCTION
