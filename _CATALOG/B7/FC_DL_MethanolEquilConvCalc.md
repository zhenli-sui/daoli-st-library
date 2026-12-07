# FC_DL_MethanolEquilConvCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTemp` | `REAL` | — | 反应温度 [degC] 200~280 / Reactor temp |
| `rPress` | `REAL` | — | 反应压力 [MPa] 3~10 / Reactor pressure |
| `rH2Pct` | `REAL` | — | 氢含量 [%] 40~80 / H2 content |
| `rCoPct` | `REAL` | — | 一氧化碳含量 [%] 5~35 / CO content |
| `rCo2Pct` | `REAL` | — | 二氧化碳含量 [%] 0~20 / CO2 content |
| `rInertPct` | `REAL` | — | 惰气含量 [%] 0~25 / Inert content |
| `rKpCo` | `REAL` | 0.0049 | CO 反应平衡常数 [-] 1E-4~0.05 / Kp for CO |
| `rKpCo2` | `REAL` | 0.0021 | CO2 反应平衡常数 [-] 1E-4~0.05 / Kp for CO2 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rConvCo` | `REAL` | — | CO 转化率 [%] 0~100 / CO conversion |
| `rConvCo2` | `REAL` | — | CO2 转化率 [%] 0~100 / CO2 conversion |
| `rEquilMethanolPct` | `REAL` | — | 平衡甲醇含量 [%] 0~30 / Equilibrium methanol |
| `rH2CoRatio` | `REAL` | — | 氢碳比 [-] 0~20 / H2/CO ratio |
| `bRatioLow` | `BOOL` | — | 氢碳比偏低 [-] TRUE/FALSE / Ratio low |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rConvCo_o : REAL, rConvCo2_o : REAL, rEquilMethanolPct_o : REAL, rH2CoRatio_o : REAL, bRatioLow_o : BOOL
r := FC_DL_MethanolEquilConvCalc(rTemp := 1.0, rPress := 1.0, rH2Pct := 1.0, rCoPct := 1.0, rCo2Pct := 1.0, rInertPct := 1.0, rKpCo := 1.0, rKpCo2 := 1.0, bValid => bValid_o, rConvCo => rConvCo_o, rConvCo2 => rConvCo2_o, rEquilMethanolPct => rEquilMethanolPct_o, rH2CoRatio => rH2CoRatio_o, bRatioLow => bRatioLow_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rTemp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPress` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rH2Pct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCoPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
