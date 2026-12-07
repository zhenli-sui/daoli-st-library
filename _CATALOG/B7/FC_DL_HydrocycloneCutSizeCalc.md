# FC_DL_HydrocycloneCutSizeCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《选矿学》（浮选/磁选/磨矿分级章）、GB/T 25952（硫化铜矿石浮选试验）、DZ/T 0199（磁铁矿可选性试验）、Krebs/Plitt 旋流器经验式、《矿浆管道输送设计手册》（Durand 临界流速）、GB 50863（尾矿设施设计规范）、ISO 9276（粒度分析表述）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fCycloneDiaMm` | `REAL` | — | 旋流器公称直径 mm / Cyclone diameter |
| `fFeedFlowM3h` | `REAL` | — | 给矿体积流量 m³/h / Feed volume flow |
| `fKcFactor` | `REAL` | — | 特征系数（标定） / Calibrated coefficient |
| `fTargetD50Um` | `REAL` | — | 目标分离粒径 μm / Target cut size |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fD50Um` | `REAL` | — | 分离粒径 d50 μm / Cut size d50 |
| `fDevPct` | `REAL` | — | 相对目标偏差 % / Deviation from target |
| `bTooCoarse` | `BOOL` | — | 偏粗（超目标 20%） / Too coarse |
| `bTooFine` | `BOOL` | — | 偏细（低目标 20%） / Too fine |

## 调用示例

```iecst
// 输出需声明同名变量：fD50Um_o : REAL, fDevPct_o : REAL, bTooCoarse_o : BOOL, bTooFine_o : BOOL
r := FC_DL_HydrocycloneCutSizeCalc(fCycloneDiaMm := 1.0, fFeedFlowM3h := 1.0, fKcFactor := 1.0, fTargetD50Um := 1.0, fD50Um => fD50Um_o, fDevPct => fDevPct_o, bTooCoarse => bTooCoarse_o, bTooFine => bTooFine_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fCycloneDiaMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fFeedFlowM3h` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fKcFactor` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fTargetD50Um` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
