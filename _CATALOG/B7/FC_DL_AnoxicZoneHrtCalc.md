# FC_DL_AnoxicZoneHrtCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《室外排水设计标准》GB 50014

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fQ` | `REAL` | — |  |
| `fVolGeom` | `REAL` | — |  |
| `fEffRatio` | `REAL` | — |  |
| `fRInternal` | `REAL` | — |  |
| `fHrtTarget` | `REAL` | — |  |
| `bModeVolNeeded` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fFlowThru` | `REAL` | — | 段 2｜实际过流与有效池容 |
| `fVolEff` | `REAL` | — |  |
| `fHrtH` | `REAL` | — |  |
| `fVolNeed` | `REAL` | — | 段 4｜反向：所需几何池容（含有效系数回推，避免"按有效池容买池子"的低级错） |
| `fShort` | `REAL` | — |  |
| `bHrtOk` | `BOOL` | — | 反算模式下，把所需池容作为主输出，HRT 输出仍按当前池容给（便于对照） |
| `bInputOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fFlowThru_o : REAL, fVolEff_o : REAL, fHrtH_o : REAL, fVolNeed_o : REAL, fShort_o : REAL, bHrtOk_o : BOOL, bInputOk_o : BOOL
r := FC_DL_AnoxicZoneHrtCalc(fQ := 1.0, fVolGeom := 1.0, fEffRatio := 1.0, fRInternal := 1.0, fHrtTarget := 1.0, bModeVolNeeded := TRUE, fFlowThru => fFlowThru_o, fVolEff => fVolEff_o, fHrtH => fHrtH_o, fVolNeed => fVolNeed_o, fShort => fShort_o, bHrtOk => bHrtOk_o, bInputOk => bInputOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fQ` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fVolGeom` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fEffRatio` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fRInternal` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
