# FB_DL_AirveyorBlowTankSeq

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bAuto` | `BOOL` | — | 自动 [-] TRUE/FALSE / Auto |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rTankPress` | `REAL` | — | 罐压 [MPa] 0~0.6 / Tank pressure |
| `rPressSet` | `REAL` | 0.30 | 加压设定 [MPa] 0.15~0.4 / Pressure set |
| `rPressMax` | `REAL` | 0.45 | 罐压上限 [MPa] 0.35~0.55 / Pressure max |
| `rTankLevel` | `REAL` | — | 料位 [%] 0~100 / Tank level |
| `bInletFb` | `BOOL` | — | 进料阀反馈 [-] TRUE/FALSE / Inlet fb |
| `bOutletFb` | `BOOL` | — | 出料阀反馈 [-] TRUE/FALSE / Outlet fb |
| `tInletMax` | `TIME` | T#90S | 进料超时 [s] 30~120 / Inlet max |
| `tPurge` | `TIME` | T#15S | 吹扫时长 [s] 5~30 / Purge time |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_BlowTank` | — | 相位 [-] 枚举 / Phase |
| `bInletCmd` | `BOOL` | — | 进料阀指令 [-] TRUE/FALSE / Inlet cmd |
| `bOutletCmd` | `BOOL` | — | 出料阀指令 [-] TRUE/FALSE / Outlet cmd |
| `bAirValveCmd` | `BOOL` | — | 进气阀指令 [-] TRUE/FALSE / Air valve cmd |
| `rCycleTime` | `REAL` | — | 循环周期 [s] 0~300 / Cycle time |
| `nCycleCount` | `INT` | — | 循环次数 [-] 0~99999 / Cycle count |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |

## 调用示例

```iecst
FB_DL_AirveyorBlowTankSeq_0(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rTankPress := 1.0, rPressSet := 1.0, rPressMax := 1.0, rTankLevel := 1.0, bInletFb := TRUE, bOutletFb := TRUE, tInletMax := T#100ms, tPurge := T#100ms);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bAuto` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTankPress` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
