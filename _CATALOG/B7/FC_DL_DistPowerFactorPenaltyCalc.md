# FC_DL_DistPowerFactorPenaltyCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《功率因数调整电费办法》

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rActiveKwh` | `REAL` | — | 有功电量 [kWh] |
| `rReactiveKwh` | `REAL` | — | 无功电量 [kvarh] |
| `rStdPf` | `REAL` | — | 考核标准功率因数（0.90 / 0.85） |
| `rBaseFeeYuan` | `REAL` | — | 电费基数 [元]（用于折算调整金额） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPf` | `REAL` | — | 周期功率因数 |
| `rAdjustPct` | `REAL` | — | 调整比例 [%]，正=增收 |
| `rAdjustYuan` | `REAL` | — | 调整金额 [元] |
| `nGrade` | `INT` | — | 1 奖励 ｜ 0 持平 ｜ 2 罚款 |
| `bPenalty` | `BOOL` | — | TRUE = 需缴力率罚款 |

## 调用示例

```iecst
// 输出需声明同名变量：rPf_o : REAL, rAdjustPct_o : REAL, rAdjustYuan_o : REAL, nGrade_o : INT, bPenalty_o : BOOL
r := FC_DL_DistPowerFactorPenaltyCalc(rActiveKwh := 1.0, rReactiveKwh := 1.0, rStdPf := 1.0, rBaseFeeYuan := 1.0, rPf => rPf_o, rAdjustPct => rAdjustPct_o, rAdjustYuan => rAdjustYuan_o, nGrade => nGrade_o, bPenalty => bPenalty_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rActiveKwh` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rReactiveKwh` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rStdPf` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rBaseFeeYuan` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
