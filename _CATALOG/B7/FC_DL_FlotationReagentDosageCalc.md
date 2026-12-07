# FC_DL_FlotationReagentDosageCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fDryFeedTph` | `REAL` | — | 干矿处理量 t/h / Dry ore feed rate |
| `fDosageGt` | `REAL` | — | 药剂单耗 g/t（干基） / Reagent dosage per dry tonne |
| `fSolutionPct` | `REAL` | — | 配液浓度 % / Solution concentration |
| `fDensityKgL` | `REAL` | — | 溶液密度 kg/L / Solution density |
| `fPumpMaxLph` | `REAL` | — | 加药泵上限 L/h / Pump capacity |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fReagentKgH` | `REAL` | — | 纯药剂质量 kg/h / Reagent mass flow |
| `fSolutionLph` | `REAL` | — | 商品溶液 L/h / Solution volume flow |
| `fPerMinMl` | `REAL` | — | 每分钟 mL（校泵用） / Millilitres per minute |
| `bOverCap` | `BOOL` | — | 超加药泵上限 / Exceeds pump capacity |

## 调用示例

```iecst
// 输出需声明同名变量：fReagentKgH_o : REAL, fSolutionLph_o : REAL, fPerMinMl_o : REAL, bOverCap_o : BOOL
r := FC_DL_FlotationReagentDosageCalc(fDryFeedTph := 1.0, fDosageGt := 1.0, fSolutionPct := 1.0, fDensityKgL := 1.0, fPumpMaxLph := 1.0, fReagentKgH => fReagentKgH_o, fSolutionLph => fSolutionLph_o, fPerMinMl => fPerMinMl_o, bOverCap => bOverCap_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fDryFeedTph` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fDosageGt` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fSolutionPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fDensityKgL` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
