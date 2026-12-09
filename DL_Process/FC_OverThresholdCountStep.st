(*==============================================================================
 * 组件名称 (Component)  : FC_OverThresholdCountStep
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   连续超阈值计数触发；件内回写计数。回落即清零，不做迟滞。计数封顶在 iNeedCount，不会无限增长。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rVal           : REAL                   输入值
//   rThresh        : REAL                   阈值
//   iNeedCount     : INT                    需要的连续周期数
//   iCurCount      : INT                    当前连续计数（件内更新）
// 计算口径 / formula: 连续超阈计数达 iNeedCount 触发；一旦回落立即清零
// 调用示例 / usage:
//   bOk := FC_OverThresholdCountStep(1.0, 1.0, 1, iCurCount);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_OverThresholdCountStep : BOOL
VAR_INPUT
    rVal : REAL;   // 输入值
    rThresh : REAL;   // 阈值
    iNeedCount : INT;   // 需要的连续周期数
END_VAR
VAR_IN_OUT
    iCurCount : INT;   // 当前连续计数（件内更新）
END_VAR
    IF rVal > rThresh THEN
        IF iCurCount < iNeedCount THEN
            iCurCount := iCurCount + 1;
        END_IF;
    ELSE
        iCurCount := 0;
    END_IF;
    FC_OverThresholdCountStep := iCurCount >= iNeedCount;
END_FUNCTION
