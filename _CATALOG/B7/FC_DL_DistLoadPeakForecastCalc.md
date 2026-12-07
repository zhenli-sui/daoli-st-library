# FC_DL_DistLoadPeakForecastCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 12325 与两部制电价执行口径

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDemandNowKw` | `REAL` | — | 当前窗口需量 [kW] |
| `rDemandTrendKw` | `REAL` | — | 上一轮平滑值 [kW] |
| `rPeakMonthKw` | `REAL` | — | 本月已出现最大需量 [kW] |
| `rAlpha` | `REAL` | — | 平滑系数 0~1 |
| `rGrowthKwPerDay` | `REAL` | — | 日均增长 [kW/天] |
| `nDaysLeft` | `INT` | — | 当月剩余天数 |
| `rDeclaredKw` | `REAL` | — | 申报需量 [kW] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rForecastKw` | `REAL` | — | 平滑后需量 [kW]（回写给 rDemandTrendKw） |
| `rPeakProjKw` | `REAL` | — | 月末峰值外推 [kW] |
| `rExceedKw` | `REAL` | — | 超申报量 [kW]，正=需削峰 |
| `bWarn` | `BOOL` | — | TRUE = 预计超申报 3% 以上 |

## 调用示例

```iecst
// 输出需声明同名变量：rForecastKw_o : REAL, rPeakProjKw_o : REAL, rExceedKw_o : REAL, bWarn_o : BOOL
r := FC_DL_DistLoadPeakForecastCalc(rDemandNowKw := 1.0, rDemandTrendKw := 1.0, rPeakMonthKw := 1.0, rAlpha := 1.0, rGrowthKwPerDay := 1.0, nDaysLeft := 1, rDeclaredKw := 1.0, rForecastKw => rForecastKw_o, rPeakProjKw => rPeakProjKw_o, rExceedKw => rExceedKw_o, bWarn => bWarn_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rDemandNowKw` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDemandTrendKw` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPeakMonthKw` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAlpha` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
