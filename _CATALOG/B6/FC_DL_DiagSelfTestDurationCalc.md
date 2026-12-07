# FC_DL_DiagSelfTestDurationCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61508-2 表 A.1（诊断自检与

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aDurationMs` | `ARRAY[0..7] OF REAL` | — | 各自检项时长 [ms] |
| `aCanCut` | `ARRAY[0..7] OF BOOL` | — | 该项是否允许裁剪 |
| `rBudgetMs` | `REAL` | — | 允许启动时间 [ms] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTotalMs` | `REAL` | — | 自检总时长 [ms] |
| `rMarginMs` | `REAL` | — | 余量 [ms]，负=超支 |
| `rCutAvailMs` | `REAL` | — | 可裁剪总量 [ms] |
| `nVerdict` | `INT` | — | 0 超支不可裁 ｜ 1 需裁剪 ｜ 2 合格 |
| `bNeedTaktChange` | `BOOL` | — | TRUE = 只能在工艺侧改节拍 |

## 调用示例

```iecst
// 输出需声明同名变量：rTotalMs_o : REAL, rMarginMs_o : REAL, rCutAvailMs_o : REAL, nVerdict_o : INT, bNeedTaktChange_o : BOOL
r := FC_DL_DiagSelfTestDurationCalc(aDurationMs := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], aCanCut := [TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE], rBudgetMs := 1.0, rTotalMs => rTotalMs_o, rMarginMs => rMarginMs_o, rCutAvailMs => rCutAvailMs_o, nVerdict => nVerdict_o, bNeedTaktChange => bNeedTaktChange_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aDurationMs` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aCanCut` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rBudgetMs` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
