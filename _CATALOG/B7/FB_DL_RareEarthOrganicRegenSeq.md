# FB_DL_RareEarthOrganicRegenSeq

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 [-] TRUE/FALSE / Enable |
| `bStart` | `BOOL` | — | 启动 [-] TRUE/FALSE / Start |
| `bReset` | `BOOL` | — | 复位 [-] 上升沿 / Reset |
| `rAlkaliConc` | `REAL` | — | 碱洗浓度 [mol/L] 0~2 / Alkali conc |
| `rAcidConc` | `REAL` | — | 酸洗浓度 [mol/L] 0~2 / Acid conc |
| `rWaterCond` | `REAL` | — | 水洗电导 [uS/cm] 0~50 / Water conductivity |
| `rTempPv` | `REAL` | — | 温度 [degC] 0~90 / Temperature |
| `rLevelPv` | `REAL` | — | 液位 [%] 0~100 / Level |
| `bPumpFb` | `BOOL` | — | 泵反馈 [-] TRUE/FALSE / Pump feedback |
| `bValveFbA` | `BOOL` | — | A 阀反馈 [-] TRUE/FALSE / Valve A feedback |
| `bValveFbB` | `BOOL` | — | B 阀反馈 [-] TRUE/FALSE / Valve B feedback |
| `nMaxRetry` | `INT` | 2 | 最大重试 [-] 0~5 / Max retry |
| `tStepTimeout` | `TIME` | T#600S | 单步超时 [s] 120~1800 / Step timeout |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `eState` | `E_DL_OrgRegen` | — | 相位 [-] 枚举 / Phase |
| `rImpurityPpm` | `REAL` | — | 杂质含量 [mg/L] 0~500 / Impurity |
| `rWaterPct` | `REAL` | — | 含水量 [%] 0~2 / Water content |
| `bQualityOk` | `BOOL` | — | 质量合格 [-] TRUE/FALSE / Quality ok |
| `nRetryCount` | `INT` | — | 重试次数 [-] 0~5 / Retry count |
| `bPumpCmd` | `BOOL` | — | 泵指令 [-] TRUE/FALSE / Pump command |
| `bValveCmdA` | `BOOL` | — | A 阀指令 [-] TRUE/FALSE / Valve A command |
| `bValveCmdB` | `BOOL` | — | B 阀指令 [-] TRUE/FALSE / Valve B command |
| `bFault` | `BOOL` | — | 故障 [-] TRUE/FALSE / Fault |
| `nFaultCode` | `INT` | — | 故障码 [-] 1~26 / Fault code |
| `sFaultText` | `STRING(80)` | — | 故障文本 [-] 文本 / Fault text |

## 调用示例

```iecst
FB_DL_RareEarthOrganicRegenSeq_0(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rAlkaliConc := 1.0, rAcidConc := 1.0, rWaterCond := 1.0, rTempPv := 1.0, rLevelPv := 1.0, bPumpFb := TRUE, bValveFbA := TRUE, bValveFbB := TRUE, nMaxRetry := 1, tStepTimeout := T#100ms);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bStart` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bReset` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAlkaliConc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
