# FC_DL_CementSeparatorCutSizeCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fAirFlowM3h` | `REAL` | — | 选粉风量 m³/h / Classifier air flow |
| `fRotorRpm` | `REAL` | — | 转子转速 r/min / Rotor speed |
| `fKcFactor` | `REAL` | — | 设备特征系数 μm·r/min per sqrt(m³/h) / Cut size coefficient |
| `fFeedTph` | `REAL` | — | 选粉机喂料 t/h / Classifier feed rate |
| `fFinesTph` | `REAL` | — | 选粉机成品 t/h / Fines output rate |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fD50Um` | `REAL` | — | 切割粒径 d50 μm / Cut size |
| `fCircLoad` | `REAL` | — | 选粉循环负荷 / Classifier circulating load |
| `iFinenessClass` | `INT` | — | 细度档 1 粗 2 正常 3 细 / Fineness class |
| `bTooCoarse` | `BOOL` | — | 偏粗（d50>60 μm） / Too coarse |
| `bTooFine` | `BOOL` | — | 偏细（d50<25 μm） / Too fine |

## 调用示例

```iecst
// 输出需声明同名变量：fD50Um_o : REAL, fCircLoad_o : REAL, iFinenessClass_o : INT, bTooCoarse_o : BOOL, bTooFine_o : BOOL
r := FC_DL_CementSeparatorCutSizeCalc(fAirFlowM3h := 1.0, fRotorRpm := 1.0, fKcFactor := 1.0, fFeedTph := 1.0, fFinesTph := 1.0, fD50Um => fD50Um_o, fCircLoad => fCircLoad_o, iFinenessClass => iFinenessClass_o, bTooCoarse => bTooCoarse_o, bTooFine => bTooFine_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fAirFlowM3h` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fRotorRpm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fKcFactor` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fFeedTph` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
