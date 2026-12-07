# FC_DL_SpectroPredUncertCalc

- 类型：**FC** ｜ 子库：DL_Algo ｜ 主题桶：B3 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPredY` | `REAL` | — | 预测值 [%] 0~100 / Predicted Y |
| `rRmsep` | `REAL` | 0.25 | RMSEP [%] 0.01~5 / RMSEP |
| `rMahalanobis` | `REAL` | — | 马氏距离 [-] 0~20 / Mahalanobis |
| `rDistLimit` | `REAL` | 3.0 | 距离阈值 [-] 1~10 / Distance limit |
| `rTempDev` | `REAL` | — | 温度偏差 [degC] -20~20 / Temperature deviation |
| `rTempCoef` | `REAL` | 0.02 | 温度系数 [%/degC] 0~0.5 / Temperature coefficient |
| `rCoefBias` | `REAL` | — | 模型偏置 [%] -5~5 / Model bias |
| `rTolAbs` | `REAL` | 0.50 | 绝对公差 [%] 0.05~5 / Absolute tolerance |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rUncertainty` | `REAL` | — | 合成不确定度 [%] 0~10 / Uncertainty |
| `rCi95Half` | `REAL` | — | 95% 置信半宽 [%] 0~20 / CI95 half width |
| `bInTol` | `BOOL` | — | 在公差内 [-] TRUE/FALSE / In tolerance |
| `nReleaseFlag` | `INT` | — | 放行标志 [-] 0/1/2 / Release flag |
| `rContribEcvPct` | `REAL` | — | 模型贡献 [%] 0~100 / RMSEP contribution |
| `rContribDistPct` | `REAL` | — | 距离贡献 [%] 0~100 / Distance contribution |
| `rContribTempPct` | `REAL` | — | 温度贡献 [%] 0~100 / Temperature contribution |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rUncertainty_o : REAL, rCi95Half_o : REAL, bInTol_o : BOOL, nReleaseFlag_o : INT, rContribEcvPct_o : REAL, rContribDistPct_o : REAL, rContribTempPct_o : REAL
r := FC_DL_SpectroPredUncertCalc(rPredY := 1.0, rRmsep := 1.0, rMahalanobis := 1.0, rDistLimit := 1.0, rTempDev := 1.0, rTempCoef := 1.0, rCoefBias := 1.0, rTolAbs := 1.0, bValid => bValid_o, rUncertainty => rUncertainty_o, rCi95Half => rCi95Half_o, bInTol => bInTol_o, nReleaseFlag => nReleaseFlag_o, rContribEcvPct => rContribEcvPct_o, rContribDistPct => rContribDistPct_o, rContribTempPct => rContribTempPct_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rPredY` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRmsep` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMahalanobis` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDistLimit` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
