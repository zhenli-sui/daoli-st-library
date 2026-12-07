# FC_DL_AlarmThresholdDriftLearn

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISA-18.2-2016 第 8/11/12 章、IEC 62682、EEMUA 191（报警系统绩效）、NAMUR NA 102、ISO 14224（维护数据口径）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fSample` | `REAL` | — | 本周期采样值 / Current sample |
| `fPrevEwma` | `REAL` | — | 上周期 EWMA 均值 / Previous EWMA mean |
| `fPrevVar` | `REAL` | — | 上周期 EWMA 方差 / Previous EWMA variance |
| `fLambda` | `REAL` | — | 平滑系数 λ（0.02~0.1） / Smoothing factor |
| `fKSigma` | `REAL` | — | 带宽倍数 K / Band multiplier |
| `nLearnCycles` | `int` | — | 已学习周期数 / Learned cycle count |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fEwma` | `REAL` | — | 更新后 EWMA 均值 / Updated EWMA |
| `fSigma` | `REAL` | — | 更新后标准差 / Updated sigma |
| `fHiLimit` | `REAL` | — | 上报警带 / Upper band |
| `fLoLimit` | `REAL` | — | 下报警带 / Lower band |
| `bOutOfBand` | `BOOL` | — | 越带（需确认，不算报警） / Out of band |
| `bWarmup` | `BOOL` | — | 预热不足（n<30） / Warm-up phase |

## 调用示例

```iecst
// 输出需声明同名变量：fEwma_o : REAL, fSigma_o : REAL, fHiLimit_o : REAL, fLoLimit_o : REAL, bOutOfBand_o : BOOL, bWarmup_o : BOOL
r := FC_DL_AlarmThresholdDriftLearn(fSample := 1.0, fPrevEwma := 1.0, fPrevVar := 1.0, fLambda := 1.0, fKSigma := 1.0, nLearnCycles := 1, fEwma => fEwma_o, fSigma => fSigma_o, fHiLimit => fHiLimit_o, fLoLimit => fLoLimit_o, bOutOfBand => bOutOfBand_o, bWarmup => bWarmup_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fSample` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fPrevEwma` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fPrevVar` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLambda` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
