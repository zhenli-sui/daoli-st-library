# FC_DL_DiagFailureRateFieldUpdate

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61124（可靠性符合性试验的

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLambdaPrior` | `REAL` | — | 先验失效率 [每 10^6 h] |
| `tOperH` | `REAL` | — | 实测累计运行小时 [h] |
| `nFailures` | `INT` | — | 观测到的失效次数 |
| `rPriorStrength` | `REAL` | — | 先验强度（等价失效个数），典型 1.0~3.0 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLambdaPost` | `REAL` | — | 后验失效率 [每 10^6 h] |
| `rMtbfPostH` | `REAL` | — | 后验 MTBF [h] |
| `rShiftPct` | `REAL` | — | 相对先验偏移 [%] |
| `bPriorUnsuitable` | `BOOL` | — | TRUE = 偏移 > 100%，先验明显不适用 |

## 调用示例

```iecst
// 输出需声明同名变量：rLambdaPost_o : REAL, rMtbfPostH_o : REAL, rShiftPct_o : REAL, bPriorUnsuitable_o : BOOL
r := FC_DL_DiagFailureRateFieldUpdate(rLambdaPrior := 1.0, tOperH := 1.0, nFailures := 1, rPriorStrength := 1.0, rLambdaPost => rLambdaPost_o, rMtbfPostH => rMtbfPostH_o, rShiftPct => rShiftPct_o, bPriorUnsuitable => bPriorUnsuitable_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rLambdaPrior` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `tOperH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nFailures` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPriorStrength` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
