# FC_DL_DistTransformerParallelCirculatingCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 1094.1（并列运行条件）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rS1Kva` | `REAL` | — | 1 号容量 [kVA] |
| `rUk1Pct` | `REAL` | — | 1 号阻抗电压 [%] |
| `rS2Kva` | `REAL` | — | 2 号容量 [kVA] |
| `rUk2Pct` | `REAL` | — | 2 号阻抗电压 [%] |
| `rTotalKva` | `REAL` | — | 并列总负载 [kVA] |
| `rVKv` | `REAL` | — | 低压侧电压 [kV] |
| `rRatioDiffPct` | `REAL` | — | 变比差 [%]，正 = 1 号二次电压偏高 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rShare1Pct` | `REAL` | — | 1 号应承担 [%] |
| `rShare2Pct` | `REAL` | — | 2 号应承担 [%] |
| `rLoad1Kva` | `REAL` | — | 1 号实际负载 [kVA] |
| `rLoad2Kva` | `REAL` | — | 2 号实际负载 [kVA] |
| `rCircKva` | `REAL` | — | 环流视在容量 [kVA] |
| `bBothOk` | `BOOL` | — | TRUE = 两台均未过载 |
| `bParallelAllowed` | `BOOL` | — | TRUE = 满足并列三条件（变比差/uk 差/容量比） |

## 调用示例

```iecst
// 输出需声明同名变量：rShare1Pct_o : REAL, rShare2Pct_o : REAL, rLoad1Kva_o : REAL, rLoad2Kva_o : REAL, rCircKva_o : REAL, bBothOk_o : BOOL, bParallelAllowed_o : BOOL
r := FC_DL_DistTransformerParallelCirculatingCalc(rS1Kva := 1.0, rUk1Pct := 1.0, rS2Kva := 1.0, rUk2Pct := 1.0, rTotalKva := 1.0, rVKv := 1.0, rRatioDiffPct := 1.0, rShare1Pct => rShare1Pct_o, rShare2Pct => rShare2Pct_o, rLoad1Kva => rLoad1Kva_o, rLoad2Kva => rLoad2Kva_o, rCircKva => rCircKva_o, bBothOk => bBothOk_o, bParallelAllowed => bParallelAllowed_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rS1Kva` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rUk1Pct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rS2Kva` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rUk2Pct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
