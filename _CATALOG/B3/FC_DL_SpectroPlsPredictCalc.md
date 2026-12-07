# FC_DL_SpectroPlsPredictCalc

- 类型：**FC** ｜ 子库：DL_Algo ｜ 主题桶：B3 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `arX` | `T_DL_SpecVec256` | — | 预处理后光谱 [AU] 0~4 / Preprocessed spectrum |
| `arLoadings` | `T_DL_SpecLoad256x16` | — | 载荷矩阵 [-] -1~1 / Loadings |
| `arWeights` | `T_DL_SpecLoad256x16` | — | 权重矩阵 [-] -1~1 / Weights |
| `arCoef` | `T_DL_SpecCoeff16` | — | 回归系数 [-] -10~10 / Coefficients |
| `rMeanY` | `REAL` | 15.0 | 因变量均值 [%] 0~100 / Mean Y |
| `rMeanX` | `REAL` | 0.4 | 光谱均值 [AU] 0~4 / Mean X |
| `nLv` | `INT` | 10 | 潜变量数 [-] 1~16 / Latent variables |
| `nPointCount` | `INT` | 256 | 有效点数 [-] 16~256 / Point count |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rScore1` | `REAL` | — | 第一潜变量得分 [-] -100~100 / Score 1 |
| `rPredY` | `REAL` | — | 预测含量 [%] 0~100 / Predicted Y |
| `rResidual` | `REAL` | — | 光谱残差 [AU] -4~4 / Residual |
| `rQResidual` | `REAL` | — | Q 残差 [-] 0~100 / Q residual |
| `bModelMismatch` | `BOOL` | — | 模型不匹配 [-] TRUE/FALSE / Model mismatch |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rScore1_o : REAL, rPredY_o : REAL, rResidual_o : REAL, rQResidual_o : REAL, bModelMismatch_o : BOOL
r := FC_DL_SpectroPlsPredictCalc(arX := 0, arLoadings := 0, arWeights := 0, arCoef := 0, rMeanY := 1.0, rMeanX := 1.0, nLv := 1, nPointCount := 1, bValid => bValid_o, rScore1 => rScore1_o, rPredY => rPredY_o, rResidual => rResidual_o, rQResidual => rQResidual_o, bModelMismatch => bModelMismatch_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `arX` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `arLoadings` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `arWeights` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `arCoef` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
