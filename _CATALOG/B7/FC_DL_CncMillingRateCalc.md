# FC_DL_CncMillingRateCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据GB/T 16461（切削加工术语）、ISO 8688（铣削刀具寿命试验）、Sandvik Coromant《Metal Cutting Technology》技术手册第 3~5 章（kc 比切削力、MRR 与功率）、F. W. Taylor《On the Art of Cutting Metals》(1907) 刀具寿命方程、ISO 230-3（机床热变形试验）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fAe` | `REAL` | — |  |
| `fAp` | `REAL` | — |  |
| `fVf` | `REAL` | — |  |
| `fRpm` | `REAL` | — |  |
| `nTeeth` | `INT` | — |  |
| `fDiaMm` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fMrr` | `REAL` | — | 段 1｜MRR：mm³/min 除 1000 得 cm³/min |
| `fFz` | `REAL` | — |  |
| `fAeRatioPct` | `REAL` | — | 段 3｜径向切深占比与过切提示 |
| `bOverEngage` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fMrr_o : REAL, fFz_o : REAL, fAeRatioPct_o : REAL, bOverEngage_o : BOOL, bOk_o : BOOL
r := FC_DL_CncMillingRateCalc(fAe := 1.0, fAp := 1.0, fVf := 1.0, fRpm := 1.0, nTeeth := 1, fDiaMm := 1.0, fMrr => fMrr_o, fFz => fFz_o, fAeRatioPct => fAeRatioPct_o, bOverEngage => bOverEngage_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fAe` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fAp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fVf` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fRpm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
