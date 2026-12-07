# FC_DL_AgriSoilWaterBalance

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据GB/T 50363（节水灌溉工程技术规范）、SL 56（灌溉试验规范）、FAO Irrigation and Drainage Paper 56（ET0 与 Kc 作物系数）、GB/T 18621（温室通风降温设计）、NY/T 1451（温室环境参数）、GB/T 6970（谷物干燥机试验方法）、GB 50072（冷库设计标准）、NRC《Nutrient Requirements of Dairy Cattle》第 7 版（TMR 干物质与 NDF）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fStoragePrev` | `REAL` | — |  |
| `fRainMm` | `REAL` | — |  |
| `fIrrMm` | `REAL` | — |  |
| `fEtcMm` | `REAL` | — |  |
| `fDrainMm` | `REAL` | — |  |
| `fFcMm` | `REAL` | — |  |
| `fWpMm` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fStorage` | `REAL` | — | 段 1｜收支 |
| `fAwPct` | `REAL` | — | 段 3｜可用水比例（分母由 Fc>Wp 保证正） |
| `bNeedIrrig` | `BOOL` | — |  |
| `bSaturated` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fStorage_o : REAL, fAwPct_o : REAL, bNeedIrrig_o : BOOL, bSaturated_o : BOOL, bOk_o : BOOL
r := FC_DL_AgriSoilWaterBalance(fStoragePrev := 1.0, fRainMm := 1.0, fIrrMm := 1.0, fEtcMm := 1.0, fDrainMm := 1.0, fFcMm := 1.0, fWpMm := 1.0, fStorage => fStorage_o, fAwPct => fAwPct_o, bNeedIrrig => bNeedIrrig_o, bSaturated => bSaturated_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fStoragePrev` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fRainMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fIrrMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fEtcMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
