# FC_DL_AirveyorPressureDropCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPipeLenH` | `REAL` | — | 水平管长 [m] 0~500 / Horizontal length |
| `rPipeLenV` | `REAL` | — | 垂直管长 [m] 0~100 / Vertical length |
| `rPipeDia` | `REAL` | 150.0 | 管径 [mm] 50~300 / Pipe diameter |
| `rBendCount` | `INT` | 6 | 弯头数 [-] 0~20 / Bend count |
| `rSolidsRate` | `REAL` | — | 固体流量 [t/h] 0~40 / Solids rate |
| `rAirFlowN` | `REAL` | — | 空气流量 [Nm3/h] 10~5000 / Air flow |
| `rGasDensity` | `REAL` | 1.2 | 气体密度 [kg/Nm3] 0.8~1.6 / Gas density |
| `rFrictionCoef` | `REAL` | 0.03 | 摩擦系数 [-] 0.01~0.1 / Friction coefficient |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rAirVelocity` | `REAL` | — | 输送风速 [m/s] 0~60 / Air velocity |
| `rPressureDrop` | `REAL` | — | 总压降 [kPa] 0~200 / Pressure drop |
| `rMinVelocity` | `REAL` | — | 最小输送风速 [m/s] 0~40 / Minimum velocity |
| `bVelocityLow` | `BOOL` | — | 风速偏低 [-] TRUE/FALSE / Velocity low |
| `bWearRisk` | `BOOL` | — | 磨损风险 [-] TRUE/FALSE / Wear risk |
| `rAirPower` | `REAL` | — | 吹送功率 [kW] 0~200 / Air power |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rAirVelocity_o : REAL, rPressureDrop_o : REAL, rMinVelocity_o : REAL, bVelocityLow_o : BOOL, bWearRisk_o : BOOL, rAirPower_o : REAL
r := FC_DL_AirveyorPressureDropCalc(rPipeLenH := 1.0, rPipeLenV := 1.0, rPipeDia := 1.0, rBendCount := 1, rSolidsRate := 1.0, rAirFlowN := 1.0, rGasDensity := 1.0, rFrictionCoef := 1.0, bValid => bValid_o, rAirVelocity => rAirVelocity_o, rPressureDrop => rPressureDrop_o, rMinVelocity => rMinVelocity_o, bVelocityLow => bVelocityLow_o, bWearRisk => bWearRisk_o, rAirPower => rAirPower_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rPipeLenH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPipeLenV` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPipeDia` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rBendCount` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
