# FB_DL_SpectroCalibUpdateSeq

- 类型：**FB** ｜ 子库：DL_Algo ｜ 主题桶：B3 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bTrigger` | `BOOL` | — | 触发 [-] TRUE/FALSE / Trigger |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rLabValue` | `REAL` | — | 实验室真值 [%] 0~100 / Lab value |
| `rPredValue` | `REAL` | — | 模型预测值 [%] 0~100 / Predicted value |
| `nSampleCount` | `INT` | — | 累计样品数 [-] 0~9999 / Sample count |
| `nRebuildCount` | `INT` | 30 | 重建阈值 [-] 0~100 / Rebuild count |
| `rSlopeLimit` | `REAL` | 0.05 | 斜率偏差限 [-] 0.01~0.2 / Slope limit |
| `rInterceptLimit` | `REAL` | 2.0 | 截距偏差限 [-] 1~5 / Intercept limit |
| `rPairRateMin` | `REAL` | 0.8 | 配对率下限 [-] 0.5~1 / Pair rate min |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_CalibUpdate` | — | 相位 [-] 枚举 / Phase |
| `rBiasB` | `REAL` | — | 截距修正量 [%] -5~5 / Bias B |
| `rSlopeA` | `REAL` | — | 斜率修正量 [-] 0.5~1.5 / Slope A |
| `bCorrected` | `BOOL` | — | 已修正 [-] TRUE/FALSE / Corrected |
| `bRebuildReq` | `BOOL` | — | 重建申请 [-] TRUE/FALSE / Rebuild request |
| `rPairRate` | `REAL` | — | 配对率 [-] 0~1 / Pair rate |
| `rRmsepAfter` | `REAL` | — | 修正后 RMSEP [%] 0~5 / RMSEP after |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 1~25 / Fault code |

## 调用示例

```iecst
FB_DL_SpectroCalibUpdateSeq_0(bEnable := TRUE, bTrigger := TRUE, bReset := TRUE, rLabValue := 1.0, rPredValue := 1.0, nSampleCount := 1, nRebuildCount := 1, rSlopeLimit := 1.0, rInterceptLimit := 1.0, rPairRateMin := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bTrigger` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLabValue` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
