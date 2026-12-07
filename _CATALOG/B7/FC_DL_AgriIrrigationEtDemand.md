# FC_DL_AgriIrrigationEtDemand

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fEt0` | `REAL` | — |  |
| `fKc` | `REAL` | — |  |
| `fAreaHa` | `REAL` | — |  |
| `fEffPct` | `REAL` | — |  |
| `fDripperLh` | `REAL` | — |  |
| `nPlants` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fEtcMm` | `REAL` | — | 段 1｜作物需水 |
| `fVolGrossM3` | `REAL` | — | 段 2｜毛需水量：mm × hm² × 10 = m³ |
| `fPerPlantL` | `REAL` | — |  |
| `fHours` | `REAL` | — |  |
| `bOverCapacity` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fEtcMm_o : REAL, fVolGrossM3_o : REAL, fPerPlantL_o : REAL, fHours_o : REAL, bOverCapacity_o : BOOL, bOk_o : BOOL
r := FC_DL_AgriIrrigationEtDemand(fEt0 := 1.0, fKc := 1.0, fAreaHa := 1.0, fEffPct := 1.0, fDripperLh := 1.0, nPlants := 1, fEtcMm => fEtcMm_o, fVolGrossM3 => fVolGrossM3_o, fPerPlantL => fPerPlantL_o, fHours => fHours_o, bOverCapacity => bOverCapacity_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fEt0` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fKc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fAreaHa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fEffPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
