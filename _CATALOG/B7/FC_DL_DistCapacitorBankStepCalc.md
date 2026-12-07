# FC_DL_DistCapacitorBankStepCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 50227 并联电容器装置设计规范

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rActiveKw` | `REAL` | — | 母线有功 [kW] / active power |
| `rReactiveKvar` | `REAL` | — | 母线无功 [kvar]，正=感性 / reactive power |
| `rPfTarget` | `REAL` | — | 目标功率因数 0~1 / target power factor |
| `rStepKvar` | `REAL` | — | 单组容量 [kvar] / step size |
| `nMaxStep` | `INT` | — | 最大组数 / max steps |
| `nCurrentStep` | `INT` | — | 当前已投组数 / current steps |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nSuggestStep` | `INT` | — | 建议投入组数 |
| `rRequiredKvar` | `REAL` | — | 所需补偿容量 [kvar] |
| `rAchievedPf` | `REAL` | — | 按建议组数投切后的功率因数 |
| `nAction` | `INT` | — | -1 退组 ｜ 0 不动 ｜ +1 进组（按组差符号） |
| `bOverComp` | `BOOL` | — | TRUE = 投切后会过补（容性无功反送） |

## 调用示例

```iecst
// 输出需声明同名变量：nSuggestStep_o : INT, rRequiredKvar_o : REAL, rAchievedPf_o : REAL, nAction_o : INT, bOverComp_o : BOOL
r := FC_DL_DistCapacitorBankStepCalc(rActiveKw := 1.0, rReactiveKvar := 1.0, rPfTarget := 1.0, rStepKvar := 1.0, nMaxStep := 1, nCurrentStep := 1, nSuggestStep => nSuggestStep_o, rRequiredKvar => rRequiredKvar_o, rAchievedPf => rAchievedPf_o, nAction => nAction_o, bOverComp => bOverComp_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rActiveKw` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rReactiveKvar` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPfTarget` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rStepKvar` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
