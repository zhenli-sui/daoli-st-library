# FB_DL_DiagIntermittentLatch

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61131-3 第 3 版边沿与计数器

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEn` | `BOOL` | — |  |
| `bSignal` | `BOOL` | — |  |
| `nNeed` | `INT` | — |  |
| `tWindow` | `TIME` | — |  |
| `bAck` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bLatched` | `BOOL` | — |  |
| `nCount` | `INT` | — |  |
| `nTotal` | `INT` | — |  |

## 调用示例

```iecst
FB_DL_DiagIntermittentLatch_0(bEn := TRUE, bSignal := TRUE, nNeed := 1, tWindow := T#100ms, bAck := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEn` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bSignal` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nNeed` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `tWindow` 边界 | T#0s / T#1ms / T#24h | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
