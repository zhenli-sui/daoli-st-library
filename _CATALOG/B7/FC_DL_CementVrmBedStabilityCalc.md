# FC_DL_CementVrmBedStabilityCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fMillDpKpa` | `REAL` | — | 磨内压差 kPa / Mill differential pressure |
| `fDpRefKpa` | `REAL` | — | 压差设定 kPa / Differential pressure setpoint |
| `fAirFlowM3h` | `REAL` | — | 循环风量 m³/h / Circulating air flow |
| `fAirRefM3h` | `REAL` | — | 风量设定 m³/h / Air flow setpoint |
| `fPressRefMpa` | `REAL` | — | 研磨压力设定 MPa / Grinding pressure setpoint |
| `fPressMinMpa` | `REAL` | — | 研磨压力下限 MPa / Min grinding pressure |
| `fPressMaxMpa` | `REAL` | — | 研磨压力上限 MPa / Max grinding pressure |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fScore` | `REAL` | — | 料床稳定性评分 0~100 / Bed stability score |
| `fPressRecMpa` | `REAL` | — | 研磨压力建议 MPa / Recommended grinding pressure |
| `fDpDevPct` | `REAL` | — | 压差偏差 %（带符号） / Signed differential pressure deviation |
| `bBedLow` | `BOOL` | — | 料床偏薄（<−15%） / Thin bed |
| `bBedHigh` | `BOOL` | — | 料床偏厚（>+15%） / Thick bed |
| `bUnstable` | `BOOL` | — | 不稳定（评分<60） / Unstable bed |

## 调用示例

```iecst
// 输出需声明同名变量：fScore_o : REAL, fPressRecMpa_o : REAL, fDpDevPct_o : REAL, bBedLow_o : BOOL, bBedHigh_o : BOOL, bUnstable_o : BOOL
r := FC_DL_CementVrmBedStabilityCalc(fMillDpKpa := 1.0, fDpRefKpa := 1.0, fAirFlowM3h := 1.0, fAirRefM3h := 1.0, fPressRefMpa := 1.0, fPressMinMpa := 1.0, fPressMaxMpa := 1.0, fScore => fScore_o, fPressRecMpa => fPressRecMpa_o, fDpDevPct => fDpDevPct_o, bBedLow => bBedLow_o, bBedHigh => bBedHigh_o, bUnstable => bUnstable_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fMillDpKpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fDpRefKpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fAirFlowM3h` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fAirRefM3h` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
