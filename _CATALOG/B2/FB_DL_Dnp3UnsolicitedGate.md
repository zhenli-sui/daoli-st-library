# FB_DL_Dnp3UnsolicitedGate

- 类型：**FB** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.4 节（非请求响应的静默期与重试）、第 4.4.2 节

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bUnsReady` | `BOOL` | — |  |
| `bSentDone` | `BOOL` | — |  |
| `rNowMs` | `REAL` | — |  |
| `rQuietMs` | `REAL` | — |  |
| `nMaxBurst` | `INT` | — |  |
| `rBackoffMs` | `REAL` | — |  |
| `bEnable` | `BOOL` | — |  |
| `bReset` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bTrigger` | `BOOL` | — | 允许发一条 UNS |
| `nBurst` | `INT` | — | 当前窗口已发次数 |
| `bBackoff` | `BOOL` | — | 处于退避 |
| `rWaitMs` | `REAL` | — | 距下次可发的剩余等待 |
| `nSuppressed` | `DINT` | — | 因门控被压下的条数 |

## 调用示例

```iecst
FB_DL_Dnp3UnsolicitedGate_0(bUnsReady := TRUE, bSentDone := TRUE, rNowMs := 1.0, rQuietMs := 1.0, nMaxBurst := 1, rBackoffMs := 1.0, bEnable := TRUE, bReset := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bUnsReady` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bSentDone` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rNowMs` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rQuietMs` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
