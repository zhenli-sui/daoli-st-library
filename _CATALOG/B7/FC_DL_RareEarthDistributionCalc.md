# FC_DL_RareEarthDistributionCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rOrgConc` | `REAL` | — | 有机相金属浓度 [g/L] 0~60 / Organic metal conc |
| `rAqConc` | `REAL` | — | 水相金属浓度 [g/L] 0.01~300 / Aqueous metal conc |
| `rOrgVol` | `REAL` | 1.0 | 有机相体积 [L] 0.1~50 / Organic volume |
| `rAqVol` | `REAL` | 1.0 | 水相体积 [L] 0.1~50 / Aqueous volume |
| `rSatConc` | `REAL` | 30.0 | 有机相饱和浓度 [g/L] 10~60 / Saturated conc |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rDistRatio` | `REAL` | — | 分配比 D [-] 0~1000 / Distribution ratio |
| `rExtractPct` | `REAL` | — | 萃取率 E [%] 0~100 / Extraction pct |
| `rSatRatio` | `REAL` | — | 饱和度 [-] 0~2 / Saturation ratio |
| `bOverSaturated` | `BOOL` | — | 过饱和 [-] TRUE/FALSE / Over saturated |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rDistRatio_o : REAL, rExtractPct_o : REAL, rSatRatio_o : REAL, bOverSaturated_o : BOOL
r := FC_DL_RareEarthDistributionCalc(rOrgConc := 1.0, rAqConc := 1.0, rOrgVol := 1.0, rAqVol := 1.0, rSatConc := 1.0, bValid => bValid_o, rDistRatio => rDistRatio_o, rExtractPct => rExtractPct_o, rSatRatio => rSatRatio_o, bOverSaturated => bOverSaturated_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rOrgConc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAqConc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rOrgVol` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAqVol` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
