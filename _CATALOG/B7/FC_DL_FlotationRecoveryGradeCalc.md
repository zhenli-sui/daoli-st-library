# FC_DL_FlotationRecoveryGradeCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fFeedTph` | `REAL` | — | 给矿干量 t/h / Feed rate |
| `fFeedGradePct` | `REAL` | — | 给矿品位 % / Feed grade |
| `fConcTph` | `REAL` | — | 精矿干量 t/h / Concentrate rate |
| `fConcGradePct` | `REAL` | — | 精矿品位 % / Concentrate grade |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fRecoveryPct` | `REAL` | — | 回收率 % / Recovery |
| `fTailingGradePct` | `REAL` | — | 尾矿品位 % / Tailing grade |
| `fEnrichRatio` | `REAL` | — | 富集比 / Enrichment ratio |
| `bMassBalanceBad` | `BOOL` | — | 金属平衡失真（负品位） / Mass balance invalid |
| `bRecoveryHigh` | `BOOL` | — | 回收率>100%（计量异常） / Recovery over 100% |

## 调用示例

```iecst
// 输出需声明同名变量：fRecoveryPct_o : REAL, fTailingGradePct_o : REAL, fEnrichRatio_o : REAL, bMassBalanceBad_o : BOOL, bRecoveryHigh_o : BOOL
r := FC_DL_FlotationRecoveryGradeCalc(fFeedTph := 1.0, fFeedGradePct := 1.0, fConcTph := 1.0, fConcGradePct := 1.0, fRecoveryPct => fRecoveryPct_o, fTailingGradePct => fTailingGradePct_o, fEnrichRatio => fEnrichRatio_o, bMassBalanceBad => bMassBalanceBad_o, bRecoveryHigh => bRecoveryHigh_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fFeedTph` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fFeedGradePct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fConcTph` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fConcGradePct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
