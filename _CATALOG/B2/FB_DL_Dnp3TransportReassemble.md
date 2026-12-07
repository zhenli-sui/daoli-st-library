# FB_DL_Dnp3TransportReassemble

- 类型：**FB** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEEE 1815-2012 第 4.3 节（传输层分段头 FIR/FIN/SEQ）、第 4.3.2 节

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bNewSeg` | `BOOL` | — |  |
| `nSeq` | `INT` | — |  |
| `bFir` | `BOOL` | — |  |
| `bFin` | `BOOL` | — |  |
| `aSeg` | `ARRAY[1..16] OF BYTE` | — |  |
| `nSegLen` | `INT` | — |  |
| `rNowMs` | `REAL` | — |  |
| `rTimeoutMs` | `REAL` | — |  |
| `bReset` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aMsg` | `ARRAY[1..128] OF BYTE` | — |  |
| `nMsgLen` | `INT` | — |  |
| `bCompletePulse` | `BOOL` | — |  |
| `nDropCount` | `DINT` | — | 段 3｜未见过 FIR 的孤儿段：丢弃，不尝试猜测 |
| `bOverflow` | `BOOL` | — | 段 5｜超长：作废，不局部保留 |
| `nExpSeq` | `INT` | — |  |
| `bInProgress` | `BOOL` | — |  |

## 调用示例

```iecst
FB_DL_Dnp3TransportReassemble_0(bNewSeg := TRUE, nSeq := 1, bFir := TRUE, bFin := TRUE, aSeg := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], nSegLen := 1, rNowMs := 1.0, rTimeoutMs := 1.0, bReset := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bNewSeg` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nSeq` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bFir` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bFin` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
