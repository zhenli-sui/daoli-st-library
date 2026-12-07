# FC_DL_DistTapChangerStepCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60214-1:2014（有载分接开关：

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rMeasuredV` | `REAL` | — | 二次侧实测电压 / measured secondary voltage |
| `rTargetV` | `REAL` | — | 目标电压（同单位） / target voltage |
| `nCurrentTap` | `INT` | — | 当前档位号 / current tap position |
| `nTapMin` | `INT` | — | 最小档位 / min tap |
| `nTapMax` | `INT` | — | 最大档位 / max tap |
| `rStepPct` | `REAL` | — | 级电压 [%]，接反时取负 / step voltage in percent |
| `rDeadbandPct` | `REAL` | — | 调压死区全带宽 [%] / deadband full width |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nSuggestTap` | `INT` | — | 建议档位（未越限时 = 当前档 + 1 档以内） |
| `nDirection` | `INT` | — | -1 降档 ｜ 0 不动 ｜ +1 升档 |
| `rDeviationPct` | `REAL` | — | 电压偏差 [%] |
| `bAtLimit` | `BOOL` | — | TRUE = 已到档位尽头仍需调压（需上级手段） |
| `rEstChangePct` | `REAL` | — | 本次动作预期电压变化 [%] |

## 调用示例

```iecst
// 输出需声明同名变量：nSuggestTap_o : INT, nDirection_o : INT, rDeviationPct_o : REAL, bAtLimit_o : BOOL, rEstChangePct_o : REAL
r := FC_DL_DistTapChangerStepCalc(rMeasuredV := 1.0, rTargetV := 1.0, nCurrentTap := 1, nTapMin := 1, nTapMax := 1, rStepPct := 1.0, rDeadbandPct := 1.0, nSuggestTap => nSuggestTap_o, nDirection => nDirection_o, rDeviationPct => rDeviationPct_o, bAtLimit => bAtLimit_o, rEstChangePct => rEstChangePct_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rMeasuredV` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTargetV` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nCurrentTap` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nTapMin` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
