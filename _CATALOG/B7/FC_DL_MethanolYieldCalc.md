# FC_DL_MethanolYieldCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rFreshFlow` | `REAL` | — | 新鲜气量 [Nm3/h] 0~100000 / Fresh gas flow |
| `rCoPct` | `REAL` | — | CO 含量 [%] 5~35 / CO content |
| `rCo2Pct` | `REAL` | — | CO2 含量 [%] 0~20 / CO2 content |
| `rCrudeFlow` | `REAL` | — | 粗甲醇产量 [t/h] 0~100 / Crude methanol flow |
| `rCrudeMethanolPct` | `REAL` | — | 粗甲醇浓度 [%] 50~95 / Crude concentration |
| `rLoopConvPct` | `REAL` | — | 回路转化率 [%] 0~100 / Loop conversion |
| `rTheoryYield` | `REAL` | 0.74 | 理论产率 [t/t] 0.7~0.78 / Theory yield |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rEffectiveGas` | `REAL` | — | 有效气量 [Nm3/h] 0~100000 / Effective gas |
| `rMethanolYield` | `REAL` | — | 甲醇产率 [t/t] 0~2 / Methanol yield |
| `rGasUtilPct` | `REAL` | — | 有效气利用率 [%] 0~100 / Gas utilization |
| `rYieldDevPct` | `REAL` | — | 产率偏差 [%] -100~100 / Yield deviation |
| `bYieldLow` | `BOOL` | — | 产率偏低 [-] TRUE/FALSE / Yield low |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rEffectiveGas_o : REAL, rMethanolYield_o : REAL, rGasUtilPct_o : REAL, rYieldDevPct_o : REAL, bYieldLow_o : BOOL
r := FC_DL_MethanolYieldCalc(rFreshFlow := 1.0, rCoPct := 1.0, rCo2Pct := 1.0, rCrudeFlow := 1.0, rCrudeMethanolPct := 1.0, rLoopConvPct := 1.0, rTheoryYield := 1.0, bValid => bValid_o, rEffectiveGas => rEffectiveGas_o, rMethanolYield => rMethanolYield_o, rGasUtilPct => rGasUtilPct_o, rYieldDevPct => rYieldDevPct_o, bYieldLow => bYieldLow_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rFreshFlow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCoPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCo2Pct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCrudeFlow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
