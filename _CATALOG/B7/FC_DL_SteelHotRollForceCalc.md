# FC_DL_SteelHotRollForceCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据《钢铁冶金学（炼钢部分）》转炉吹炼章、GB/T 34217 连铸坯、YB/T 4115 加热炉、Sims 热轧轧制力式、《冷轧带钢酸洗工艺》酸耗化学计量 · Sims 轧制力式（简化 Qp）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rSigmaMpa` | `REAL` | — | 变形抗力 MPa / flow stress |
| `rWidthMm` | `REAL` | — | 带钢宽度 mm / strip width |
| `rRollR` | `REAL` | — | 工作辊半径 m / roll radius |
| `rDraftM` | `REAL` | — | 压下量 m / draft |
| `rHmeanM` | `REAL` | — | 平均厚度 m / mean thickness |
| `rFmaxKn` | `REAL` | — | 轧机最大轧制力 kN / max force |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rForceMn` | `REAL` | — | 轧制力 MN / rolling force |
| `rTorqueMNm` | `REAL` | — | 轧制力矩 MN*m / torque |
| `rUtil` | `REAL` | — | 能力利用率 0~1+ / utilisation |
| `iTier` | `INT` | — | 0 余量足 1 接近上限 2 超能力 9 非法 / tier |

## 调用示例

```iecst
// 输出需声明同名变量：rForceMn_o : REAL, rTorqueMNm_o : REAL, rUtil_o : REAL, iTier_o : INT
r := FC_DL_SteelHotRollForceCalc(rSigmaMpa := 1.0, rWidthMm := 1.0, rRollR := 1.0, rDraftM := 1.0, rHmeanM := 1.0, rFmaxKn := 1.0, rForceMn => rForceMn_o, rTorqueMNm => rTorqueMNm_o, rUtil => rUtil_o, iTier => iTier_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rSigmaMpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rWidthMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRollR` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDraftM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
