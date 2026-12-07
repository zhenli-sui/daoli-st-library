# FB_DL_AirveyorLinePurgeSeq

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rLineDp` | `REAL` | — | 末段压降 [MPa] 0~0.3 / Line dp |
| `rLineDpMax` | `REAL` | 0.06 | 压降上限 [MPa] 0.02~0.15 / Dp max |
| `rAirFlow` | `REAL` | — | 吹扫风量 [Nm3/h] 0~5000 / Air flow |
| `rAirFlowRated` | `REAL` | 1200.0 | 额定风量 [Nm3/h] 100~3000 / Air flow rated |
| `rPurgePress` | `REAL` | 0.5 | 吹扫压力 [MPa] 0.3~0.8 / Purge pressure |
| `tPulse` | `TIME` | T#5S | 脉冲时长 [s] 2~15 / Pulse time |
| `nMaxRetry` | `INT` | 2 | 最大重试 [-] 1~5 / Max retry |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_LinePurge` | — | 相位 [-] 枚举 / Phase |
| `bPurgeValveCmd` | `BOOL` | — | 吹扫阀指令 [-] TRUE/FALSE / Purge valve cmd |
| `rDpDropPct` | `REAL` | — | 压降回落率 [%] -100~100 / Dp drop pct |
| `bBlocked` | `BOOL` | — | 堵管 [-] TRUE/FALSE / Blocked |
| `nRetryCount` | `INT` | — | 重试轮次 [-] 0~5 / Retry count |
| `bManualClearReq` | `BOOL` | — | 请求人工清管 [-] TRUE/FALSE / Manual clear |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |

## 调用示例

```iecst
FB_DL_AirveyorLinePurgeSeq_0(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rLineDp := 1.0, rLineDpMax := 1.0, rAirFlow := 1.0, rAirFlowRated := 1.0, rPurgePress := 1.0, tPulse := T#100ms, nMaxRetry := 1);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLineDp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
