# FC_DL_PelletMillPowerLoadCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rVoltage` | `REAL` | — | 线电压 [V] 300~450 / Line voltage |
| `rCurrent` | `REAL` | — | 线电流 [A] 0~600 / Line current |
| `rPowerFactor` | `REAL` | 0.87 | 功率因数 [-] 0.7~1.0 / Power factor |
| `rThroughput` | `REAL` | — | 产能 [t/h] 0~40 / Throughput |
| `rRatedPower` | `REAL` | 160.0 | 额定功率 [kW] 50~400 / Rated power |
| `rThroughputMin` | `REAL` | 0.5 | 产能下限 [t/h] 0.1~2 / Throughput floor |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rActivePower` | `REAL` | — | 有功功率 [kW] 0~500 / Active power |
| `rLoadPct` | `REAL` | — | 负载率 [%] 0~200 / Load pct |
| `rKwhPerTon` | `REAL` | — | 吨电耗 [kWh/t] 0~50 / kWh per ton |
| `nDiagCode` | `INT` | — | 工况诊断 [-] 0~3 / Diagnosis |
| `bDiagAlarm` | `BOOL` | — | 诊断告警 [-] TRUE/FALSE / Diag alarm |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rActivePower_o : REAL, rLoadPct_o : REAL, rKwhPerTon_o : REAL, nDiagCode_o : INT, bDiagAlarm_o : BOOL
r := FC_DL_PelletMillPowerLoadCalc(rVoltage := 1.0, rCurrent := 1.0, rPowerFactor := 1.0, rThroughput := 1.0, rRatedPower := 1.0, rThroughputMin := 1.0, bValid => bValid_o, rActivePower => rActivePower_o, rLoadPct => rLoadPct_o, rKwhPerTon => rKwhPerTon_o, nDiagCode => nDiagCode_o, bDiagAlarm => bDiagAlarm_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rVoltage` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCurrent` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPowerFactor` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rThroughput` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
