# FC_DL_SteelCcmMoldHeatFluxCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 第 9 章结晶器传热

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rFlowLpm` | `REAL` | — | 冷却水量 L/min / water flow |
| `rDeltaT` | `REAL` | — | 进出水温差 K / delta T |
| `rPerimM` | `REAL` | — | 结晶器周长 m / perimeter |
| `rLenM` | `REAL` | — | 有效长度 m / effective length |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rQkwm2` | `REAL` | — | 热流密度 kW/m2 / heat flux |
| `rQmw` | `REAL` | — | 热流密度 MW/m2 / heat flux MW |
| `iTier` | `INT` | — | 0 正常 1 偏低 2 过高 9 非法 / tier |

## 调用示例

```iecst
// 输出需声明同名变量：rQkwm2_o : REAL, rQmw_o : REAL, iTier_o : INT
r := FC_DL_SteelCcmMoldHeatFluxCalc(rFlowLpm := 1.0, rDeltaT := 1.0, rPerimM := 1.0, rLenM := 1.0, rQkwm2 => rQkwm2_o, rQmw => rQmw_o, iTier => iTier_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rFlowLpm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDeltaT` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPerimM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLenM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
