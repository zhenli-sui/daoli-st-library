# FC_DL_UvTransmittanceDoseCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB 50014 第 6.11 节（消毒）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fDoseNom` | `REAL` | — |  |
| `fUvt` | `REAL` | — |  |
| `fUvtRef` | `REAL` | — |  |
| `fDoseNeed` | `REAL` | — |  |
| `fFlowRatio` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fDoseEff` | `REAL` | — | 段 3｜有效剂量：流量增大 → 停留时间缩短 → 剂量线性下降 |
| `fUvtFactor` | `REAL` | — |  |
| `fPowerRatio` | `REAL` | — | 无效剂量，给一个明显超限的值促使动作 |
| `fMargin` | `REAL` | — |  |
| `nTier` | `INT` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fDoseEff_o : REAL, fUvtFactor_o : REAL, fPowerRatio_o : REAL, fMargin_o : REAL, nTier_o : INT, bOk_o : BOOL
r := FC_DL_UvTransmittanceDoseCalc(fDoseNom := 1.0, fUvt := 1.0, fUvtRef := 1.0, fDoseNeed := 1.0, fFlowRatio := 1.0, fDoseEff => fDoseEff_o, fUvtFactor => fUvtFactor_o, fPowerRatio => fPowerRatio_o, fMargin => fMargin_o, nTier => nTier_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fDoseNom` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fUvt` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fUvtRef` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fDoseNeed` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
