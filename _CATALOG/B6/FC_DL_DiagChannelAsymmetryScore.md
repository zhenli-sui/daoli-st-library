# FC_DL_DiagChannelAsymmetryScore

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61508-6 附录 B（1oo2 结构中的

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rChA` | `REAL` | — | 通道 A 值 |
| `rChB` | `REAL` | — | 通道 B 值 |
| `rRef` | `REAL` | — | 独立参考值 |
| `rSigma` | `REAL` | — | 单通道噪声标准差 |
| `rK` | `REAL` | — | 异常倍数（典型 3） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDeltaAB` | `REAL` | — | 通道间偏差 |
| `rScore` | `REAL` | — | 不对称强度 0~100 |
| `nVerdict` | `INT` | — | 0 正常 ｜ 1 漂移 ｜ 2 单通道故障嫌疑 ｜ 3 共因嫌疑 |
| `bCommonCause` | `BOOL` | — | TRUE = 两路同向偏离参考（查共因，不换表） |

## 调用示例

```iecst
// 输出需声明同名变量：rDeltaAB_o : REAL, rScore_o : REAL, nVerdict_o : INT, bCommonCause_o : BOOL
r := FC_DL_DiagChannelAsymmetryScore(rChA := 1.0, rChB := 1.0, rRef := 1.0, rSigma := 1.0, rK := 1.0, rDeltaAB => rDeltaAB_o, rScore => rScore_o, nVerdict => nVerdict_o, bCommonCause => bCommonCause_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rChA` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rChB` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRef` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSigma` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
