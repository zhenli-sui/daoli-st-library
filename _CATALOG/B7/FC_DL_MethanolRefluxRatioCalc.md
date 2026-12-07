# FC_DL_MethanolRefluxRatioCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rRefluxFlow` | `REAL` | — | 回流量 [m3/h] 0~60 / Reflux flow |
| `rDistillateFlow` | `REAL` | — | 馏出量 [m3/h] 0~40 / Distillate flow |
| `rFeedFlow` | `REAL` | — | 进料量 [m3/h] 0~80 / Feed flow |
| `rFeedMethanol` | `REAL` | — | 进料甲醇 [%] 40~95 / Feed methanol |
| `rTopMethanol` | `REAL` | — | 塔顶甲醇 [%] 90~100 / Top methanol |
| `rBottomMethanol` | `REAL` | — | 塔釜甲醇 [%] 0~5 / Bottom methanol |
| `rAlpha` | `REAL` | 2.8 | 相对挥发度 [-] 2.2~3.5 / Relative volatility |
| `rQFactor` | `REAL` | 0.8 | 进料热状况 q [-] 0.3~1.0 / Feed q factor |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rRefluxRatio` | `REAL` | — | 操作回流比 [-] 0~10 / Operating reflux ratio |
| `rRmin` | `REAL` | — | 最小回流比 [-] 0~10 / Minimum reflux ratio |
| `rRatioToMin` | `REAL` | — | R/Rmin [-] 0~10 / Ratio to minimum |
| `bOverReflux` | `BOOL` | — | 回流比过大 [-] TRUE/FALSE / Over reflux |
| `bUnderReflux` | `BOOL` | — | 回流比过小 [-] TRUE/FALSE / Under reflux |
| `rTheoStages` | `REAL` | — | 理论级数 [-] 0~100 / Theoretical stages |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rRefluxRatio_o : REAL, rRmin_o : REAL, rRatioToMin_o : REAL, bOverReflux_o : BOOL, bUnderReflux_o : BOOL, rTheoStages_o : REAL
r := FC_DL_MethanolRefluxRatioCalc(rRefluxFlow := 1.0, rDistillateFlow := 1.0, rFeedFlow := 1.0, rFeedMethanol := 1.0, rTopMethanol := 1.0, rBottomMethanol := 1.0, rAlpha := 1.0, rQFactor := 1.0, bValid => bValid_o, rRefluxRatio => rRefluxRatio_o, rRmin => rRmin_o, rRatioToMin => rRatioToMin_o, bOverReflux => bOverReflux_o, bUnderReflux => bUnderReflux_o, rTheoStages => rTheoStages_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rRefluxFlow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDistillateFlow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFeedFlow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFeedMethanol` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
