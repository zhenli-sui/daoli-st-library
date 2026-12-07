# FC_DL_UdsFrameP2TimeoutCheck

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISO 14229-1（UDS 服务与 NRC）、ISO 15765-2（ISO-TP 多帧）、ASAM MCD-1 XCP v1.5（命令码与 PID）、ASAM MCD-1 CCP v2.1（CRO/DTO）、SAE J1979 / ISO 15031-5（OBD-II PID 与 DTC）、SAE J2012（DTC 编码）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fElapsedMs` | `REAL` | — | 本次等待已耗时 ms / Elapsed time |
| `fP2Ms` | `REAL` | — | P2 时限 ms / P2 timeout |
| `fP2StarMs` | `REAL` | — | P2* 时限 ms / P2 extended timeout |
| `bPendingSeen` | `BOOL` | — | 已收到 0x78 / Pending seen |
| `fSincePendingMs` | `REAL` | — | 距最近一次 0x78 的 ms / Time since last pending |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bTimeout` | `BOOL` | — | 超时 / Timeout |
| `iPhase` | `INT` | — | 1 等首响应 2 等终响应 / Wait phase |
| `fRemainMs` | `REAL` | — | 剩余时限 ms / Remaining time |

## 调用示例

```iecst
// 输出需声明同名变量：bTimeout_o : BOOL, iPhase_o : INT, fRemainMs_o : REAL
r := FC_DL_UdsFrameP2TimeoutCheck(fElapsedMs := 1.0, fP2Ms := 1.0, fP2StarMs := 1.0, bPendingSeen := TRUE, fSincePendingMs := 1.0, bTimeout => bTimeout_o, iPhase => iPhase_o, fRemainMs => fRemainMs_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fElapsedMs` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fP2Ms` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fP2StarMs` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bPendingSeen` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
