# FC_DL_PelletMillDurabilityCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rWeightBefore` | `REAL` | — | 试验前质量 [g] 40~500 / Weight before |
| `rWeightAfter` | `REAL` | — | 试验后质量 [g] 40~500 / Weight after |
| `rMoisture` | `REAL` | — | 颗粒水分 [%] 8~22 / Moisture |
| `rStarchGelPct` | `REAL` | — | 淀粉糊化度 [%] 0~100 / Starch gelatinization |
| `rTempOut` | `REAL` | — | 出料温度 [degC] 20~100 / Outlet temp |
| `rWeightBeforeMin` | `REAL` | 50.0 | 防除零下限 [g] 10~100 / Weight floor |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rPdiPct` | `REAL` | — | 耐久性指数 [%] 0~100 / PDI |
| `rFinesPct` | `REAL` | — | 粉化率 [%] 0~100 / Fines |
| `nQualityGrade` | `INT` | — | 质量等级 [-] 1/2/3 / Quality grade |
| `rMoistureDev` | `REAL` | — | 水分偏差 [%] -20~20 / Moisture deviation |
| `bMoistureHighRisk` | `BOOL` | — | 水分高风险 [-] TRUE/FALSE / Moisture high risk |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rPdiPct_o : REAL, rFinesPct_o : REAL, nQualityGrade_o : INT, rMoistureDev_o : REAL, bMoistureHighRisk_o : BOOL
r := FC_DL_PelletMillDurabilityCalc(rWeightBefore := 1.0, rWeightAfter := 1.0, rMoisture := 1.0, rStarchGelPct := 1.0, rTempOut := 1.0, rWeightBeforeMin := 1.0, bValid => bValid_o, rPdiPct => rPdiPct_o, rFinesPct => rFinesPct_o, nQualityGrade => nQualityGrade_o, rMoistureDev => rMoistureDev_o, bMoistureHighRisk => bMoistureHighRisk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rWeightBefore` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rWeightAfter` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMoisture` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rStarchGelPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
