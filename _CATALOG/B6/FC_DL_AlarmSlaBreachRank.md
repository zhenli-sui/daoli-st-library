# FC_DL_AlarmSlaBreachRank

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISA-18.2-2016 第 8/11/12 章、IEC 62682、EEMUA 191（报警系统绩效）、NAMUR NA 102、ISO 14224（维护数据口径）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fAckDelayS` | `REAL` | — | 实际确认时延 s / Acknowledgement delay |
| `fSlaS` | `REAL` | — | SLA 时延 s / SLA limit |
| `iPriority` | `INT` | — | 优先级 1~4（1 最高） / Priority class |
| `nRepeat` | `INT` | — | 同班重复次数 / Repeat count in shift |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fBreachRatio` | `REAL` | — | 违约比 / Breach ratio |
| `fRankScore` | `REAL` | — | 排名分 / Rank score |
| `bBreached` | `BOOL` | — | 已违约（ratio>1） / Breached |
| `bEscalate` | `BOOL` | — | 升级治理（score≥4） / Escalate for rationalisation |

## 调用示例

```iecst
// 输出需声明同名变量：fBreachRatio_o : REAL, fRankScore_o : REAL, bBreached_o : BOOL, bEscalate_o : BOOL
r := FC_DL_AlarmSlaBreachRank(fAckDelayS := 1.0, fSlaS := 1.0, iPriority := 1, nRepeat := 1, fBreachRatio => fBreachRatio_o, fRankScore => fRankScore_o, bBreached => bBreached_o, bEscalate => bEscalate_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fAckDelayS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fSlaS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `iPriority` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nRepeat` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
