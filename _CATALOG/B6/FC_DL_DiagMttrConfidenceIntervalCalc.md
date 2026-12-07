# FC_DL_DiagMttrConfidenceIntervalCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60300-3-1 维修性（对数正态

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLnMeanH` | `REAL` | — | ln(维修时长[h]) 的样本均值 |
| `rLnSd` | `REAL` | — | ln(维修时长[h]) 的样本标准差 |
| `nSamples` | `INT` | — | 样本数 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rMttrGeoH` | `REAL` | — | 几何均值 [h]（MTTR 中位口径） |
| `rLowerH` | `REAL` | — | 95% 区间下限 [h] |
| `rUpperH` | `REAL` | — | 95% 区间上限 [h] |
| `rWidthRatio` | `REAL` | — | 区间宽/几何均值（越小越可靠） |
| `bSufficient` | `BOOL` | — | TRUE = 样本数 >= 5，区间可用 |

## 调用示例

```iecst
// 输出需声明同名变量：rMttrGeoH_o : REAL, rLowerH_o : REAL, rUpperH_o : REAL, rWidthRatio_o : REAL, bSufficient_o : BOOL
r := FC_DL_DiagMttrConfidenceIntervalCalc(rLnMeanH := 1.0, rLnSd := 1.0, nSamples := 1, rMttrGeoH => rMttrGeoH_o, rLowerH => rLowerH_o, rUpperH => rUpperH_o, rWidthRatio => rWidthRatio_o, bSufficient => bSufficient_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rLnMeanH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLnSd` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nSamples` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
