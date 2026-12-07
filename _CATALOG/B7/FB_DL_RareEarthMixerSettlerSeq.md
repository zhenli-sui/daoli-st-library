# FB_DL_RareEarthMixerSettlerSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset rising edge |
| `rSetMixSpeed` | `REAL` | 100.0 | 混合转速设定 [rpm] 90~120 / Mixer speed setpoint |
| `tMixTime` | `TIME` | T#180S | 混合时长 [s] 120~300 / Mix duration |
| `tSettleTime` | `TIME` | T#300S | 澄清时长 [s] 180~600 / Settling duration |
| `rInterfaceLevel` | `REAL` | — | 相界面位实测 [%] 0~100 / Interface level measured |
| `rInterfaceHiLimit` | `REAL` | 60.0 | 界面高限 [%] 55~75 / Interface high limit |
| `rInterfaceLoLimit` | `REAL` | 40.0 | 界面低限 [%] 25~45 / Interface low limit |
| `rAqValveFb` | `BOOL` | — | 水相阀位反馈 [-] TRUE/FALSE / Aqueous valve feedback |
| `rOrgValveFb` | `BOOL` | — | 有机相阀位反馈 [-] TRUE/FALSE / Organic valve feedback |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_RareEarthMSS` | — | 运行相位 [-] 枚举 / Sequence phase |
| `bMixerRun` | `BOOL` | — | 搅拌运行 [-] TRUE/FALSE / Mixer running |
| `bAqValveOpen` | `BOOL` | — | 水相阀开 [-] TRUE/FALSE / Aqueous valve open |
| `bOrgValveOpen` | `BOOL` | — | 有机相阀开 [-] TRUE/FALSE / Organic valve open |
| `bSettleDone` | `BOOL` | — | 澄清完成 [-] TRUE/FALSE / Settling done |
| `rActualSpeed` | `REAL` | — | 实际转速指令 [rpm] 0~120 / Actual speed command |
| `bFault` | `BOOL` | — | 故障标志 [-] TRUE/FALSE / Fault flag |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |
| `tPhaseElapsed` | `TIME` | — | 本相已历时 [s] 0~3600 / Elapsed in current phase |

## 调用示例

```iecst
FB_DL_RareEarthMixerSettlerSeq_0(bEnable := TRUE, bReset := TRUE, rSetMixSpeed := 1.0, tMixTime := T#100ms, tSettleTime := T#100ms, rInterfaceLevel := 1.0, rInterfaceHiLimit := 1.0, rInterfaceLoLimit := 1.0, rAqValveFb := TRUE, rOrgValveFb := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSetMixSpeed` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `tMixTime` 边界 | T#0s / T#1ms / T#24h | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
