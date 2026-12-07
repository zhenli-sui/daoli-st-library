# FC_DL_DigesterFoamingRiskIndex

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 CJJ 131《污泥处理处置

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fVfaAlk` | `REAL` | — |  |
| `fFoamM` | `REAL` | — |  |
| `fLoadVs` | `REAL` | — |  |
| `fTempDrop` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fScore` | `REAL` | — | 段 6｜合成与分级 |
| `nTier` | `INT` | — |  |
| `nMainCause` | `INT` | — |  |
| `fPartVfa` | `REAL` | — |  |
| `fPartFoam` | `REAL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fScore_o : REAL, nTier_o : INT, nMainCause_o : INT, fPartVfa_o : REAL, fPartFoam_o : REAL, bOk_o : BOOL
r := FC_DL_DigesterFoamingRiskIndex(fVfaAlk := 1.0, fFoamM := 1.0, fLoadVs := 1.0, fTempDrop := 1.0, fScore => fScore_o, nTier => nTier_o, nMainCause => nMainCause_o, fPartVfa => fPartVfa_o, fPartFoam => fPartFoam_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fVfaAlk` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fFoamM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fLoadVs` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fTempDrop` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
