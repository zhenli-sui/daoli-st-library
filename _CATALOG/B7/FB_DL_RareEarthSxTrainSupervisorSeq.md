# FB_DL_RareEarthSxTrainSupervisorSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bStop` | `BOOL` | — | 停车 [-] TRUE/FALSE / Stop |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `nStageCount` | `INT` | 40 | 级数 [-] 10~60 / Stage count |
| `rTotalAqFlow` | `REAL` | — | 水相总流量 [m3/h] 1~200 / Total aqueous flow |
| `rTotalOrgFlow` | `REAL` | — | 有机相总流量 [m3/h] 1~200 / Total organic flow |
| `rRatioSet` | `REAL` | 2.0 | 目标相比 [-] 1.0~5.0 / Ratio setpoint |
| `rBarrenConcPv` | `REAL` | — | 贫液浓度 [g/L] 0~5 / Barren conc |
| `rBarrenConcSet` | `REAL` | 0.20 | 贫液浓度目标 [g/L] 0.05~2 / Barren set |
| `rRampPctPerMin` | `REAL` | 5.0 | 斜坡速率 [%/min] 1~20 / Ramp rate |
| `tClearTimeout` | `TIME` | T#600S | 单级澄清超时 [s] 120~1800 / Clear timeout |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_SxTrain` | — | 相位 [-] 枚举 / Phase |
| `rRatioActual` | `REAL` | — | 实际相比 [-] 0~10 / Actual ratio |
| `rRampProgressPct` | `REAL` | — | 斜坡进度 [%] 0~100 / Ramp progress |
| `bAllStageRunning` | `BOOL` | — | 全级运行 [-] TRUE/FALSE / All stages running |
| `nStageFaultMask` | `DWORD` | — | 级故障掩码 [-] 位掩码 / Stage fault mask |
| `nWorstStageNo` | `INT` | — | 最差级号 [-] 0~60 / Worst stage |
| `bLineTripped` | `BOOL` | — | 全线下泄 [-] TRUE/FALSE / Line tripped |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 1~28 / Fault code |
| `tRunTime` | `TIME` | — | 运行时长 [s] 0~86400 / Run time |

## 调用示例

```iecst
FB_DL_RareEarthSxTrainSupervisorSeq_0(bEnable := TRUE, bStart := TRUE, bStop := TRUE, bReset := TRUE, nStageCount := 1, rTotalAqFlow := 1.0, rTotalOrgFlow := 1.0, rRatioSet := 1.0, rBarrenConcPv := 1.0, rBarrenConcSet := 1.0, rRampPctPerMin := 1.0, tClearTimeout := T#100ms);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStop` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
