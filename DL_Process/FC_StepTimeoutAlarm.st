(*==============================================================================
 * 组件名称 (Component)  : FC_StepTimeoutAlarm
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   单步超时报警判断；未使能时恒 FALSE（用于维护模式屏蔽报警）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   tStepElapsed   : TIME                   本步已驻留时间
//   tMaxStepTime   : TIME                   步超时阈值
//   bEnable        : BOOL                   使能
// 计算口径 / formula: 使能 且 驻留时间 >= 阈值
// 调用示例 / usage:
//   bOk := FC_StepTimeoutAlarm(T#1S, T#1S, TRUE);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_StepTimeoutAlarm : BOOL
VAR_INPUT
    tStepElapsed : TIME;   // 本步已驻留时间
    tMaxStepTime : TIME;   // 步超时阈值
    bEnable : BOOL;   // 使能
END_VAR
    FC_StepTimeoutAlarm := bEnable AND (tStepElapsed >= tMaxStepTime);
END_FUNCTION
