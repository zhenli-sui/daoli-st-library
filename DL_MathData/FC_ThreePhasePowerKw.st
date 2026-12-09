(*==============================================================================
 * 组件名称 (Component)  : FC_ThreePhasePowerKw
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   三相有功功率估算（kW）；线电压线电流制式，功率因数由调用方给定（不内算）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rLineVoltV     : REAL                   线电压 V
//   rLineCurrA     : REAL                   线电流 A
//   rPowerFactor   : REAL                   功率因数 cosφ
// 计算口径 / formula: P = sqrt(3) * U_line * I_line * cosφ / 1000
// 调用示例 / usage:
//   REAL := FC_ThreePhasePowerKw(1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_ThreePhasePowerKw : REAL
VAR_INPUT
    rLineVoltV : REAL;   // 线电压 V
    rLineCurrA : REAL;   // 线电流 A
    rPowerFactor : REAL;   // 功率因数 cosφ
END_VAR
    FC_ThreePhasePowerKw := 1.7320508 * rLineVoltV * rLineCurrA * rPowerFactor / 1000.0;
END_FUNCTION
