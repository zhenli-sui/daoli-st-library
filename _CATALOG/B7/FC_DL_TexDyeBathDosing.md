# FC_DL_TexDyeBathDosing

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据GB/T 4743（纱线线密度测定）、GB/T 398（棉本色纱线）、GB/T 4669（机织物单位面积质量测定）、ISO 2060（纱线线密度）、《棉纺手册》第 3 版（支数换算与织造工艺）、GB/T 8629（染色浴比与助剂）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fFabricKg` | `REAL` | — |  |
| `fLr` | `REAL` | — |  |
| `fChemGperL` | `REAL` | — |  |
| `fStockPct` | `REAL` | — |  |
| `fStockDensity` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fBathL` | `REAL` | — | 段 1｜浴量与纯量 |
| `fChemKg` | `REAL` | — |  |
| `fStockL` | `REAL` | — |  |
| `fWaterL` | `REAL` | — | 段 3｜补水与浓缩比 |
| `bTooConcentrated` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fBathL_o : REAL, fChemKg_o : REAL, fStockL_o : REAL, fWaterL_o : REAL, bTooConcentrated_o : BOOL, bOk_o : BOOL
r := FC_DL_TexDyeBathDosing(fFabricKg := 1.0, fLr := 1.0, fChemGperL := 1.0, fStockPct := 1.0, fStockDensity := 1.0, fBathL => fBathL_o, fChemKg => fChemKg_o, fStockL => fStockL_o, fWaterL => fWaterL_o, bTooConcentrated => bTooConcentrated_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fFabricKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLr` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fChemGperL` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fStockPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
