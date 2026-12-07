# FB_DL_PortSpreaderTwistLockSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <集装箱吊具安全操作规程> 第 4 节旋锁联锁 与 GB/T 3811 起重机安全规程

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bLockFL` | `BOOL` | — |  |
| `bLockFR` | `BOOL` | — |  |
| `bLockRL` | `BOOL` | — |  |
| `bLockRR` | `BOOL` | — |  |
| `bOpenFL` | `BOOL` | — |  |
| `bOpenFR` | `BOOL` | — |  |
| `bOpenRL` | `BOOL` | — |  |
| `bOpenRR` | `BOOL` | — |  |
| `bCmdLift` | `BOOL` | — |  |
| `bCmdRelease` | `BOOL` | — |  |
| `bReset` | `BOOL` | — |  |
| `rTimeoutS` | `REAL` | — |  |
| `rDtS` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bLiftAllow` | `BOOL` | — | TRUE = 允许起升 |
| `bReleaseAllow` | `BOOL` | — | TRUE = 允许脱开 |
| `nLockCount` | `INT` | — | 已闭角数 0~4 |
| `rMidStateS` | `REAL` | — | 中间态持续 [s] |
| `bStuckLatch` | `BOOL` | — | 超时锁存 |

## 调用示例

```iecst
FB_DL_PortSpreaderTwistLockSeq_0(bLockFL := TRUE, bLockFR := TRUE, bLockRL := TRUE, bLockRR := TRUE, bOpenFL := TRUE, bOpenFR := TRUE, bOpenRL := TRUE, bOpenRR := TRUE, bCmdLift := TRUE, bCmdRelease := TRUE, bReset := TRUE, rTimeoutS := 1.0, rDtS := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bLockFL` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bLockFR` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bLockRL` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bLockRR` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
