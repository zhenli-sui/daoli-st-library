# FC_DL_AgriTmrRationMix

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fDmNeedKg` | `REAL` | — |  |
| `nHeads` | `INT` | — |  |
| `fDmAPct` | `REAL` | — |  |
| `fInclAPct` | `REAL` | — |  |
| `fDmBPct` | `REAL` | — |  |
| `fInclBPct` | `REAL` | — |  |
| `fDmCPct` | `REAL` | — |  |
| `fInclCPct` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fWetAkg` | `REAL` | — | 段 2｜逐料反算湿重 |
| `fWetBkg` | `REAL` | — |  |
| `fWetCkg` | `REAL` | — |  |
| `fWetTotalKg` | `REAL` | — |  |
| `bSumOk` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fWetAkg_o : REAL, fWetBkg_o : REAL, fWetCkg_o : REAL, fWetTotalKg_o : REAL, bSumOk_o : BOOL, bOk_o : BOOL
r := FC_DL_AgriTmrRationMix(fDmNeedKg := 1.0, nHeads := 1, fDmAPct := 1.0, fInclAPct := 1.0, fDmBPct := 1.0, fInclBPct := 1.0, fDmCPct := 1.0, fInclCPct := 1.0, fWetAkg => fWetAkg_o, fWetBkg => fWetBkg_o, fWetCkg => fWetCkg_o, fWetTotalKg => fWetTotalKg_o, bSumOk => bSumOk_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fDmNeedKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nHeads` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fDmAPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fInclAPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
