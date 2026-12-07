# FC_DL_MagSepFieldGradientCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fFieldKaM` | `REAL` | — | 背景场强 kA/m / Background field strength |
| `fGradKaM2` | `REAL` | — | 场强梯度 kA/m² / Field gradient |
| `fChiSi` | `REAL` | — | 矿物体积磁化率 SI / Volume susceptibility |
| `fFeedSizeUm` | `REAL` | — | 给矿特征粒度 μm / Feed characteristic size |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fForceKnM3` | `REAL` | — | 单位体积磁力 kN/m³ / Magnetic force per volume |
| `fForcePerKg` | `REAL` | — | 比磁力 N/kg（按 3.2 t/m³） / Force per mass |
| `bFineDrag` | `BOOL` | — | 细粒拖曳占优（<20 μm） / Fine-particle drag dominance |
| `bFieldMarginal` | `BOOL` | — | 场强偏低（<120 kA/m） / Marginal field |

## 调用示例

```iecst
// 输出需声明同名变量：fForceKnM3_o : REAL, fForcePerKg_o : REAL, bFineDrag_o : BOOL, bFieldMarginal_o : BOOL
r := FC_DL_MagSepFieldGradientCalc(fFieldKaM := 1.0, fGradKaM2 := 1.0, fChiSi := 1.0, fFeedSizeUm := 1.0, fForceKnM3 => fForceKnM3_o, fForcePerKg => fForcePerKg_o, bFineDrag => bFineDrag_o, bFieldMarginal => bFieldMarginal_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fFieldKaM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fGradKaM2` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fChiSi` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fFeedSizeUm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
