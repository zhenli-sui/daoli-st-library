# FB_DL_DistBusAutoTransferSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 DL/T 526 备用电源自动投入装置

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 备自投投入（软压板） |
| `bInhibit` | `BOOL` | — | 闭锁（发电机并网、检修、手动方式等） |
| `bWorkVoltOk` | `BOOL` | — | 工作进线有压 |
| `bStandbyVoltOk` | `BOOL` | — | 备用电源有压 |
| `bWorkClosed` | `BOOL` | — | 工作进线断路器合位（辅助触点回读） |
| `bTieClosed` | `BOOL` | — | 母联断路器合位（辅助触点回读） |
| `tDelay` | `TIME` | — | 失压确认延时，典型 T#0.5s~T#2s |
| `tGap` | `TIME` | — | 跳闸到合母联的死区时间，典型 T#200ms~T#500ms |
| `tVerify` | `TIME` | — | 合闸后电压恢复确认时间，典型 T#2s |
| `bReset` | `BOOL` | — | 复位（上升沿清状态并重新武装） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bTripWork` | `BOOL` | — | 跳工作进线令 |
| `bCloseTie` | `BOOL` | — | 合母联令 |
| `nState` | `INT` | — | 状态码，见头注 |
| `bDone` | `BOOL` | — | TRUE = 切换成功并保持 |
| `bFailed` | `BOOL` | — | TRUE = 切换失败并闭锁 |
| `bArmed` | `BOOL` | — | TRUE = 可动作（已武装且未闭锁） |
| `tStateElapsed` | `TIME` | — | 当前状态已持续时间（诊断用） |

## 调用示例

```iecst
FB_DL_DistBusAutoTransferSeq_0(bEnable := TRUE, bInhibit := TRUE, bWorkVoltOk := TRUE, bStandbyVoltOk := TRUE, bWorkClosed := TRUE, bTieClosed := TRUE, tDelay := T#100ms, tGap := T#100ms, tVerify := T#100ms, bReset := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bInhibit` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bWorkVoltOk` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStandbyVoltOk` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
