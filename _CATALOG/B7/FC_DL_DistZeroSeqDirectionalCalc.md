# FC_DL_DistZeroSeqDirectionalCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 DL/T 872 小电流接地系统单相接地

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rIaA` | `REAL` | — | A 相电流幅值 [A] |
| `rIaDeg` | `REAL` | — | A 相电流相位 [deg] |
| `rIbA` | `REAL` | — |  |
| `rIbDeg` | `REAL` | — |  |
| `rIcA` | `REAL` | — |  |
| `rIcDeg` | `REAL` | — |  |
| `rU0V` | `REAL` | — | 零序电压幅值 [V]（3U0 或 U0，与装置口径一致） |
| `rU0Deg` | `REAL` | — | 零序电压相位 [deg] |
| `rI0ThrA` | `REAL` | — | 零序电流启动门槛 [A] |
| `rAngThrDeg` | `REAL` | — | 方向门槛 [deg]，建议 60~75 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rI0A` | `REAL` | — | 零序电流幅值 [A] |
| `rAngDeg` | `REAL` | — | 零序电流相对零序电压的角度 [deg] |
| `bCandidate` | `BOOL` | — | TRUE = 本线路符合故障线路方向特征 |
| `nConfidence` | `INT` | — | 0 无效 ｜ 1 弱 ｜ 2 中 ｜ 3 强（幅值+角度双裕度） |

## 调用示例

```iecst
// 输出需声明同名变量：rI0A_o : REAL, rAngDeg_o : REAL, bCandidate_o : BOOL, nConfidence_o : INT
r := FC_DL_DistZeroSeqDirectionalCalc(rIaA := 1.0, rIaDeg := 1.0, rIbA := 1.0, rIbDeg := 1.0, rIcA := 1.0, rIcDeg := 1.0, rU0V := 1.0, rU0Deg := 1.0, rI0ThrA := 1.0, rAngThrDeg := 1.0, rI0A => rI0A_o, rAngDeg => rAngDeg_o, bCandidate => bCandidate_o, nConfidence => nConfidence_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rIaA` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rIaDeg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rIbA` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rIbDeg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
