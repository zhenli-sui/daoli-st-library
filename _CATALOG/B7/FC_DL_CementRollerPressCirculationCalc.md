# FC_DL_CementRollerPressCirculationCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fFreshTph` | `REAL` | — | 新喂料 t/h / Fresh feed rate |
| `fRecircTph` | `REAL` | — | 回料 t/h / Circulating load rate |
| `fFinesTph` | `REAL` | — | 成品（合格细粉）t/h / Finished fines rate |
| `fPowerKw` | `REAL` | — | 辊压机功率 kW / Roller press power |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fCircRatio` | `REAL` | — | 循环负荷比 K / Circulation ratio |
| `fThroughputTph` | `REAL` | — | 通过量 t/h / Pass throughput |
| `fSpecPowerKwhT` | `REAL` | — | 比功耗 kWh/t / Specific power |
| `fYieldPct` | `REAL` | — | 成品率 % / Fines yield |
| `bUnderPressed` | `BOOL` | — | 挤压不足（K<0.8） / Under-pressed |
| `bOverCirc` | `BOOL` | — | 循环失控（K>2.5） / Excess circulation |

## 调用示例

```iecst
// 输出需声明同名变量：fCircRatio_o : REAL, fThroughputTph_o : REAL, fSpecPowerKwhT_o : REAL, fYieldPct_o : REAL, bUnderPressed_o : BOOL, bOverCirc_o : BOOL
r := FC_DL_CementRollerPressCirculationCalc(fFreshTph := 1.0, fRecircTph := 1.0, fFinesTph := 1.0, fPowerKw := 1.0, fCircRatio => fCircRatio_o, fThroughputTph => fThroughputTph_o, fSpecPowerKwhT => fSpecPowerKwhT_o, fYieldPct => fYieldPct_o, bUnderPressed => bUnderPressed_o, bOverCirc => bOverCirc_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fFreshTph` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fRecircTph` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fFinesTph` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fPowerKw` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
