# FC_DL_FlotationFrothRemovalCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fFrothDepthMm` | `REAL` | — | 泡沫层厚度 mm / Froth depth |
| `fCellAreaM2` | `REAL` | — | 单槽液面面积 m² / Cell surface area |
| `fFrothDensityKgL` | `REAL` | — | 泡沫密度 kg/L / Froth density |
| `fFrothOutKgH` | `REAL` | — | 泡沫产品刮出量 kg/h / Froth removal rate |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fFrothMassKg` | `REAL` | — | 泡沫层持留质量 kg / Froth mass hold-up |
| `fRefreshMin` | `REAL` | — | 泡沫更新周期 min / Froth refresh time |
| `bStarved` | `BOOL` | — | 更新过慢（>8 min） / Under-scraped |
| `bFlooded` | `BOOL` | — | 更新过快（<0.8 min，易夹带） / Over-scraped |

## 调用示例

```iecst
// 输出需声明同名变量：fFrothMassKg_o : REAL, fRefreshMin_o : REAL, bStarved_o : BOOL, bFlooded_o : BOOL
r := FC_DL_FlotationFrothRemovalCalc(fFrothDepthMm := 1.0, fCellAreaM2 := 1.0, fFrothDensityKgL := 1.0, fFrothOutKgH := 1.0, fFrothMassKg => fFrothMassKg_o, fRefreshMin => fRefreshMin_o, bStarved => bStarved_o, bFlooded => bFlooded_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fFrothDepthMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fCellAreaM2` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fFrothDensityKgL` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fFrothOutKgH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
