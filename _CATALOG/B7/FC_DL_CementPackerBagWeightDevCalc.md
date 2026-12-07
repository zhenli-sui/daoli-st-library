# FC_DL_CementPackerBagWeightDevCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fSetKg` | `REAL` | — | 设定净含量 kg / Target net weight |
| `nCount` | `INT` | — | 样本数 / Sample count |
| `fSumKg` | `REAL` | — | 样本总和 kg / Sum of weights |
| `fSumSqKg` | `REAL` | — | 样本平方和 kg² / Sum of squares |
| `fMinKg` | `REAL` | — | 样本最小值 kg / Minimum weight |
| `fMaxKg` | `REAL` | — | 样本最大值 kg / Maximum weight |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fMeanKg` | `REAL` | — | 样本均值 kg / Mean weight |
| `fStdKg` | `REAL` | — | 样本标准差 kg / Std deviation |
| `fDevPct` | `REAL` | — | 均值相对偏差 % / Mean deviation % |
| `fTolKg` | `REAL` | — | 允许短缺量 T kg / Tolerable shortage |
| `bMeanShort` | `BOOL` | — | 均值亏量超 T / Mean shortage |
| `bSingleShort` | `BOOL` | — | 单件低于 Qn−2T / Single underweight |
| `bLotOk` | `BOOL` | — | 批量合格 / Lot accepted |

## 调用示例

```iecst
// 输出需声明同名变量：fMeanKg_o : REAL, fStdKg_o : REAL, fDevPct_o : REAL, fTolKg_o : REAL, bMeanShort_o : BOOL, bSingleShort_o : BOOL, bLotOk_o : BOOL
r := FC_DL_CementPackerBagWeightDevCalc(fSetKg := 1.0, nCount := 1, fSumKg := 1.0, fSumSqKg := 1.0, fMinKg := 1.0, fMaxKg := 1.0, fMeanKg => fMeanKg_o, fStdKg => fStdKg_o, fDevPct => fDevPct_o, fTolKg => fTolKg_o, bMeanShort => bMeanShort_o, bSingleShort => bSingleShort_o, bLotOk => bLotOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fSetKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nCount` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fSumKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fSumSqKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
