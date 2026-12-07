# FC_DL_CementMillBallGradingCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 21372（硅酸盐水泥熟料）、GB 175（通用硅酸盐水泥）、GB 16780（水泥单位产品能耗限额）、JC/T 730（水泥回转窑热平衡测定）、《水泥工业粉磨系统设计手册》（辊压机联合粉磨/立磨）、《水泥窑余热发电技术》（SP 炉）、HJ 662（水泥窑 NOx 治理 SNCR）、JJF 1070（定量包装商品净含量计量检验）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fMillDiaM` | `REAL` | — | 磨机有效内径 m / Mill effective diameter |
| `fMillLenM` | `REAL` | — | 磨机有效长度 m / Mill effective length |
| `fBallLoadT` | `REAL` | — | 装球量 t / Ball charge mass |
| `fBallBulkT` | `REAL` | — | 钢球堆密度 t/m³ / Ball bulk density |
| `fMotorKw` | `REAL` | — | 主电机功率 kW / Main motor power |
| `fOutputTph` | `REAL` | — | 台时产量 t/h / Mill output |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fVolumeM3` | `REAL` | — | 有效容积 m³ / Effective volume |
| `fFillRatio` | `REAL` | — | 填充率 φ / Fill ratio |
| `fSpecPowerKwhT` | `REAL` | — | 比功耗 kWh/t / Specific power |
| `bFillLow` | `BOOL` | — | 填充率不足（<0.28） / Fill ratio low |
| `bFillHigh` | `BOOL` | — | 填充率过高（>0.35） / Fill ratio high |

## 调用示例

```iecst
// 输出需声明同名变量：fVolumeM3_o : REAL, fFillRatio_o : REAL, fSpecPowerKwhT_o : REAL, bFillLow_o : BOOL, bFillHigh_o : BOOL
r := FC_DL_CementMillBallGradingCalc(fMillDiaM := 1.0, fMillLenM := 1.0, fBallLoadT := 1.0, fBallBulkT := 1.0, fMotorKw := 1.0, fOutputTph := 1.0, fVolumeM3 => fVolumeM3_o, fFillRatio => fFillRatio_o, fSpecPowerKwhT => fSpecPowerKwhT_o, bFillLow => bFillLow_o, bFillHigh => bFillHigh_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fMillDiaM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fMillLenM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fBallLoadT` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fBallBulkT` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
