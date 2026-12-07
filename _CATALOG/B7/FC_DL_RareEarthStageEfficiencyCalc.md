# FC_DL_RareEarthStageEfficiencyCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rAqInConc` | `REAL` | — | 水相进口浓度 [g/L] 0.5~300 / Aqueous inlet conc |
| `rAqOutConc` | `REAL` | — | 水相出口浓度 [g/L] 0.01~300 / Aqueous outlet conc |
| `rOrgInConc` | `REAL` | — | 有机相进口浓度 [g/L] 0~60 / Organic inlet conc |
| `rOrgOutConc` | `REAL` | — | 有机相出口浓度 [g/L] 0~60 / Organic outlet conc |
| `rEquilAqConc` | `REAL` | — | 与出口有机相平衡的水相浓度 [g/L] 0.01~300 / Equilibrium aqueous conc |
| `rMinDelta` | `REAL` | 1.0E-3 | 防除零下限 [g/L] 1E-6~0.1 / Min delta floor |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rStageEff` | `REAL` | — | 级效率 [-] 0~1 / Stage efficiency |
| `rStageEffPct` | `REAL` | — | 级效率百分比 [%] 0~100 / Efficiency pct |
| `bEffLow` | `BOOL` | — | 效率偏低 [-] TRUE/FALSE / Efficiency low |
| `rMassBalanceErrPct` | `REAL` | — | 总量闭合偏差 [%] -100~100 / Mass balance error |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rStageEff_o : REAL, rStageEffPct_o : REAL, bEffLow_o : BOOL, rMassBalanceErrPct_o : REAL
r := FC_DL_RareEarthStageEfficiencyCalc(rAqInConc := 1.0, rAqOutConc := 1.0, rOrgInConc := 1.0, rOrgOutConc := 1.0, rEquilAqConc := 1.0, rMinDelta := 1.0, bValid => bValid_o, rStageEff => rStageEff_o, rStageEffPct => rStageEffPct_o, bEffLow => bEffLow_o, rMassBalanceErrPct => rMassBalanceErrPct_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rAqInConc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAqOutConc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rOrgInConc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rOrgOutConc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
