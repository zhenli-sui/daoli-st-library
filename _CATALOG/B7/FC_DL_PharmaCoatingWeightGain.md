# FC_DL_PharmaCoatingWeightGain

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 《Pharmaceutical Coating Technology》第 4 章（增重与固含量衡算）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCoreW` | `REAL` | — |  |
| `rCoatedW` | `REAL` | — |  |
| `rTargetPct` | `REAL` | — |  |
| `rTolPct` | `REAL` | — |  |
| `rPieces` | `REAL` | — |  |
| `rSolidPct` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rGainPct` | `REAL` | — | 段 1｜增重（分母片芯） |
| `rDevPct` | `REAL` | — |  |
| `rSolidUsedKg` | `REAL` | — |  |
| `rCoatedMassKg` | `REAL` | — |  |
| `bPass` | `BOOL` | — |  |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：rGainPct_o : REAL, rDevPct_o : REAL, rSolidUsedKg_o : REAL, rCoatedMassKg_o : REAL, bPass_o : BOOL, bValid_o : BOOL
r := FC_DL_PharmaCoatingWeightGain(rCoreW := 1.0, rCoatedW := 1.0, rTargetPct := 1.0, rTolPct := 1.0, rPieces := 1.0, rSolidPct := 1.0, rGainPct => rGainPct_o, rDevPct => rDevPct_o, rSolidUsedKg => rSolidUsedKg_o, rCoatedMassKg => rCoatedMassKg_o, bPass => bPass_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rCoreW` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCoatedW` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTargetPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTolPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
