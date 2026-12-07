# FB_DL_MethanolPurgeSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bAuto` | `BOOL` | — | 自动 [-] TRUE/FALSE / Auto |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rInertPct` | `REAL` | — | 惰气含量 [%] 0~30 / Inert |
| `rInertSet` | `REAL` | 15.0 | 惰气目标 [%] 10~20 / Inert set |
| `rH2Purity` | `REAL` | — | 回收氢纯度 [%] 0~100 / H2 purity |
| `rH2PurityMin` | `REAL` | 85.0 | 氢纯度下限 [%] 80~95 / Purity min |
| `rPurgeFlow` | `REAL` | — | 弛放流量 [Nm3/h] 0~5000 / Purge flow |
| `bPurgeValveFb` | `BOOL` | — | 弛放阀反馈 [-] TRUE/FALSE / Purge valve feedback |
| `rPurgeStepPct` | `REAL` | 5.0 | 步进量 [%] 1~20 / Step |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_Purge` | — | 相位 [-] 枚举 / Phase |
| `rPurgeValveCmdPct` | `REAL` | — | 弛放阀指令 [%] 0~100 / Purge valve cmd |
| `rPurgeFlowCalc` | `REAL` | — | 弛放流量核算 [Nm3/h] 0~5000 / Purge flow calc |
| `bRecoveryOn` | `BOOL` | — | 回收投用 [-] TRUE/FALSE / Recovery on |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 0~199 / Fault code |

## 调用示例

```iecst
FB_DL_MethanolPurgeSeq_0(bEnable := TRUE, bAuto := TRUE, bReset := TRUE, rInertPct := 1.0, rInertSet := 1.0, rH2Purity := 1.0, rH2PurityMin := 1.0, rPurgeFlow := 1.0, bPurgeValveFb := TRUE, rPurgeStepPct := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bAuto` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rInertPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
