(*==============================================================================
 * 组件名称 (Component)  : FC_AirDensityIdeal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   理想气体空气密度计算（kg/m³）；压力取绝对压力 kPa，温度取摄氏度内部转 K。绝对零度附近返回 0.0。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rPressKpa      : REAL                   绝对压力 kPa
//   rTempC         : REAL                   温度 ℃
// 计算口径 / formula: rho = P / (R * T), R(air)=0.287 kJ/(kg·K)
// 调用示例 / usage:
//   REAL := FC_AirDensityIdeal(1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_AirDensityIdeal : REAL
VAR_INPUT
    rPressKpa : REAL;   // 绝对压力 kPa
    rTempC : REAL;   // 温度 ℃
END_VAR
    IF ABS(rTempC + 273.15) < 1.0E-9 THEN
        FC_AirDensityIdeal := 0.0;
    ELSE
        FC_AirDensityIdeal := rPressKpa / (0.287 * (rTempC + 273.15));
    END_IF;
END_FUNCTION
