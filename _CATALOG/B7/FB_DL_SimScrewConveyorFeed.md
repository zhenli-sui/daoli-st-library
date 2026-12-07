# FB_DL_SimScrewConveyorFeed

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 CEMA《Screw Conveyor Engineering Guide》第 2 章（能力与填充系数）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rD` | `REAL` | — |  |
| `rPitch` | `REAL` | — |  |
| `rSpeedRpm` | `REAL` | — |  |
| `rFill` | `REAL` | — |  |
| `rBulkDensity` | `REAL` | — |  |
| `rMaxTph` | `REAL` | — |  |
| `bFeedPresent` | `BOOL` | — |  |
| `bReverse` | `BOOL` | — |  |
| `rDt` | `REAL` | — |  |
| `bReset` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTph` | `REAL` | — | 实际给料能力 [t/h] |
| `rKgPerSec` | `REAL` | — | [kg/s] |
| `rTotalKg` | `REAL` | — | 累计给料 [kg] |
| `rIdleSec` | `REAL` | — | 空转时长 [s] |
| `bStarved` | `BOOL` | — | 断料 |
| `bClamped` | `BOOL` | — | 被 rMaxTph 夹紧 |

## 调用示例

```iecst
FB_DL_SimScrewConveyorFeed_0(rD := 1.0, rPitch := 1.0, rSpeedRpm := 1.0, rFill := 1.0, rBulkDensity := 1.0, rMaxTph := 1.0, bFeedPresent := TRUE, bReverse := TRUE, rDt := 1.0, bReset := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rD` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPitch` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSpeedRpm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFill` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
