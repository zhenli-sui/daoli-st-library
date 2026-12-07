# FC_DL_CementSncrNsrCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fNoXInMgNm3` | `REAL` | — | 入口 NOx mg/Nm³ / Inlet NOx |
| `fNoXOutMgNm3` | `REAL` | — | 出口 NOx mg/Nm³ / Outlet NOx |
| `fGasFlowNm3h` | `REAL` | — | 烟气量 Nm³/h / Flue gas flow |
| `fNsr` | `REAL` | — | 氨氮摩尔比 NSR / NSR |
| `fNh3ConcPct` | `REAL` | — | 氨水浓度 % / Ammonia solution concentration |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fNoXRemovedKgH` | `REAL` | — | 脱除 NOx（NO₂当量）kg/h / NOx removed |
| `fNh3MolH` | `REAL` | — | NH₃ 摩尔流量 mol/h / NH3 molar flow |
| `fNh3KgH` | `REAL` | — | 纯 NH₃ 质量 kg/h / Pure NH3 mass |
| `fSolutionKgH` | `REAL` | — | 商品氨水 kg/h / Ammonia solution mass |
| `bNsrHigh` | `BOOL` | — | NSR>1.5（逃逸风险） / NSR too high |
| `bNsrLow` | `BOOL` | — | NSR<1.0（量不足） / NSR too low |

## 调用示例

```iecst
// 输出需声明同名变量：fNoXRemovedKgH_o : REAL, fNh3MolH_o : REAL, fNh3KgH_o : REAL, fSolutionKgH_o : REAL, bNsrHigh_o : BOOL, bNsrLow_o : BOOL
r := FC_DL_CementSncrNsrCalc(fNoXInMgNm3 := 1.0, fNoXOutMgNm3 := 1.0, fGasFlowNm3h := 1.0, fNsr := 1.0, fNh3ConcPct := 1.0, fNoXRemovedKgH => fNoXRemovedKgH_o, fNh3MolH => fNh3MolH_o, fNh3KgH => fNh3KgH_o, fSolutionKgH => fSolutionKgH_o, bNsrHigh => bNsrHigh_o, bNsrLow => bNsrLow_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fNoXInMgNm3` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fNoXOutMgNm3` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fGasFlowNm3h` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fNsr` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
