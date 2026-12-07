# FC_DL_SteelRhCirculationRateCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · 第 7 章 RH 真空脱气循环流量经验式

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rGasNl` | `REAL` | — | 提升气体流量 Nl/min / lift gas |
| `rNozzleD` | `REAL` | — | 浸渍管内径 m / snorkel diameter |
| `rWeightT` | `REAL` | — | 钢水重量 t / steel weight |
| `rTreatMin` | `REAL` | — | 已处理时间 min / treated time |
| `rTargetTurn` | `REAL` | — | 目标循环倍数 / target turnovers |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rQc` | `REAL` | — | 循环流量 t/min / circulation rate |
| `rTurn` | `REAL` | — | 已循环倍数 / turnovers |
| `rTNeed` | `REAL` | — | 达目标所需总时间 min / time needed |
| `iTier` | `INT` | — | 0 充足 1 不足 9 非法 / tier |

## 调用示例

```iecst
// 输出需声明同名变量：rQc_o : REAL, rTurn_o : REAL, rTNeed_o : REAL, iTier_o : INT
r := FC_DL_SteelRhCirculationRateCalc(rGasNl := 1.0, rNozzleD := 1.0, rWeightT := 1.0, rTreatMin := 1.0, rTargetTurn := 1.0, rQc => rQc_o, rTurn => rTurn_o, rTNeed => rTNeed_o, iTier => iTier_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rGasNl` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rNozzleD` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rWeightT` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTreatMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
