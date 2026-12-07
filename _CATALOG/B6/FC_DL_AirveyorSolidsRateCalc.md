# FC_DL_AirveyorSolidsRateCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCycleMass` | `REAL` | — | 每循环输送质量 [kg] 1~2000 / Mass per cycle |
| `rCycleTime` | `REAL` | — | 循环周期 [s] 1~600 / Cycle time |
| `rAirFlowN` | `REAL` | — | 压缩空气流量 [Nm3/h] 10~5000 / Air flow |
| `rAirDensity` | `REAL` | 1.2 | 空气密度 [kg/Nm3] 0.8~1.6 / Air density |
| `rCycleTimeMin` | `REAL` | 10.0 | 周期下限 [s] 1~60 / Cycle floor |
| `rDevTol` | `REAL` | 0.08 | 双路偏差容限 [-] 0.01~0.3 / Deviation tolerance |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rSolidsFlow` | `REAL` | — | 固体质量流量 [kg/h] 0~200000 / Solids flow |
| `rSolidsRate` | `REAL` | — | 固体流量 [t/h] 0~200 / Solids rate |
| `rSolidsGasRatio` | `REAL` | — | 固气比 [kg/kg] 0~20 / Solids gas ratio |
| `bRatioHigh` | `BOOL` | — | 固气比过高 [-] TRUE/FALSE / Ratio high |
| `bCycleDev` | `BOOL` | — | 周期偏差 [-] TRUE/FALSE / Cycle deviation |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rSolidsFlow_o : REAL, rSolidsRate_o : REAL, rSolidsGasRatio_o : REAL, bRatioHigh_o : BOOL, bCycleDev_o : BOOL
r := FC_DL_AirveyorSolidsRateCalc(rCycleMass := 1.0, rCycleTime := 1.0, rAirFlowN := 1.0, rAirDensity := 1.0, rCycleTimeMin := 1.0, rDevTol := 1.0, bValid => bValid_o, rSolidsFlow => rSolidsFlow_o, rSolidsRate => rSolidsRate_o, rSolidsGasRatio => rSolidsGasRatio_o, bRatioHigh => bRatioHigh_o, bCycleDev => bCycleDev_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rCycleMass` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCycleTime` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAirFlowN` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAirDensity` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
