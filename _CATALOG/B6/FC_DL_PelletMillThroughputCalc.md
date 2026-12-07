# FC_DL_PelletMillThroughputCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rBeltWeight` | `REAL` | — | 皮带单位长度料重 [kg/m] 1~80 / Belt weight |
| `rBeltSpeed` | `REAL` | — | 皮带线速 [m/s] 0.05~1.5 / Belt speed |
| `rDieHoleCount` | `INT` | 1800 | 模孔数 [-] 200~5000 / Die hole count |
| `rDieHoleDia` | `REAL` | 4.0 | 模孔直径 [mm] 3.5~6 / Hole diameter |
| `rDieWidth` | `REAL` | 380.0 | 环模有效宽度 [mm] 200~500 / Die width |
| `rBulkDensity` | `REAL` | 650.0 | 堆密度 [kg/m3] 600~700 / Bulk density |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rThroughput` | `REAL` | — | 瞬时产能 [t/h] 0~50 / Throughput |
| `rOpenAreaPct` | `REAL` | — | 开孔率 [%] 0~20 / Open area pct |
| `rSpecificOutput` | `REAL` | — | 单位环面产能 [t/h/m2] 0~200 / Specific output |
| `bDeviationAlarm` | `BOOL` | — | 双路偏差告警 [-] TRUE/FALSE / Deviation alarm |
| `rDailyEstimate` | `REAL` | — | 日产能估算 [t] 0~1200 / Daily estimate |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rThroughput_o : REAL, rOpenAreaPct_o : REAL, rSpecificOutput_o : REAL, bDeviationAlarm_o : BOOL, rDailyEstimate_o : REAL
r := FC_DL_PelletMillThroughputCalc(rBeltWeight := 1.0, rBeltSpeed := 1.0, rDieHoleCount := 1, rDieHoleDia := 1.0, rDieWidth := 1.0, rBulkDensity := 1.0, bValid => bValid_o, rThroughput => rThroughput_o, rOpenAreaPct => rOpenAreaPct_o, rSpecificOutput => rSpecificOutput_o, bDeviationAlarm => bDeviationAlarm_o, rDailyEstimate => rDailyEstimate_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rBeltWeight` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rBeltSpeed` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDieHoleCount` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDieHoleDia` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
