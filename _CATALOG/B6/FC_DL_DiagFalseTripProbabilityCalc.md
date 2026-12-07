# FC_DL_DiagFalseTripProbabilityCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61508-6 附录 B（表决组

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLambdaSafePer1e6h` | `REAL` | — | 安全侧（误动）失效率 [每 10^6 h] |
| `rBeta` | `REAL` | — | 共因比例 β（0~0.1） |
| `rTiH` | `REAL` | — | 检验间隔 [h] |
| `nVote` | `INT` | — | 1 / 2 / 3 对应 1oo1 / 1oo2 / 2oo3 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rStrPer1e6h` | `REAL` | — | 误跳闸率 [每 10^6 h] |
| `rMtbfSpuriousH` | `REAL` | — | 误跳闸前平均时间 [h] |
| `bAcceptable` | `BOOL` | — | TRUE = MTBF_sp >= 87600 h（约 10 年，工程惯例） |
| `bValid` | `BOOL` | — | TRUE = 表决结构合法 |

## 调用示例

```iecst
// 输出需声明同名变量：rStrPer1e6h_o : REAL, rMtbfSpuriousH_o : REAL, bAcceptable_o : BOOL, bValid_o : BOOL
r := FC_DL_DiagFalseTripProbabilityCalc(rLambdaSafePer1e6h := 1.0, rBeta := 1.0, rTiH := 1.0, nVote := 1, rStrPer1e6h => rStrPer1e6h_o, rMtbfSpuriousH => rMtbfSpuriousH_o, bAcceptable => bAcceptable_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rLambdaSafePer1e6h` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rBeta` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTiH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nVote` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
