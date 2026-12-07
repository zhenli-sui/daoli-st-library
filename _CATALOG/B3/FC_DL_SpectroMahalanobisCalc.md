# FC_DL_SpectroMahalanobisCalc

- 类型：**FC** ｜ 子库：DL_Algo ｜ 主题桶：B3 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `arSpectrum` | `T_DL_SpecVec256` | — | 光谱 [AU] 0~4 / Spectrum |
| `arMean` | `T_DL_SpecVec256` | — | 均值谱 [AU] 0~4 / Mean spectrum |
| `arInvCov` | `T_DL_SpecCov8` | — | 潜变量逆协方差 [-] -10~10 / Inverse covariance |
| `arTopScores` | `T_DL_SpecScore8` | — | 前 8 个得分 [-] -100~100 / Top scores |
| `nPointCount` | `INT` | 256 | 有效点数 [-] 16~256 / Point count |
| `nLv` | `INT` | 5 | 潜变量数 [-] 1~8 / Latent variables |
| `rDistLimit` | `REAL` | 3.0 | 马氏距离阈值 [-] 1~10 / Distance limit |
| `rRmsEcv` | `REAL` | 0.0100 | RMSECV [AU] 1E-6~1 / RMSECV |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rMahalanobis` | `REAL` | — | 马氏距离 [-] 0~100 / Mahalanobis |
| `rSpecResidual` | `REAL` | — | 光谱残差 [AU] 0~4 / Spectrum residual |
| `bOutlier` | `BOOL` | — | 异常 [-] TRUE/FALSE / Outlier |
| `nOutlierType` | `INT` | — | 异常类型 [-] 0~3 / Outlier type |
| `rConfidence` | `REAL` | — | 置信度 [-] 0~1 / Confidence |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rMahalanobis_o : REAL, rSpecResidual_o : REAL, bOutlier_o : BOOL, nOutlierType_o : INT, rConfidence_o : REAL
r := FC_DL_SpectroMahalanobisCalc(arSpectrum := 0, arMean := 0, arInvCov := 0, arTopScores := 0, nPointCount := 1, nLv := 1, rDistLimit := 1.0, rRmsEcv := 1.0, bValid => bValid_o, rMahalanobis => rMahalanobis_o, rSpecResidual => rSpecResidual_o, bOutlier => bOutlier_o, nOutlierType => nOutlierType_o, rConfidence => rConfidence_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `arSpectrum` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `arMean` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `arInvCov` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `arTopScores` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
