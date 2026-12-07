# FC_DL_SludgeBulkingIndexJudge

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据《室外排水设计标准》GB 50014

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fSv30` | `REAL` | — |  |
| `fMlss` | `REAL` | — |  |
| `fFm` | `REAL` | — |  |
| `fBodIn` | `REAL` | — |  |
| `fNIn` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fSvi` | `REAL` | — | 段 2｜SVI |
| `nTier` | `INT` | — |  |
| `nCause` | `INT` | — | 低负荷 → 丝状菌竞争优势 |
| `bNutriRatioWarn` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fSvi_o : REAL, nTier_o : INT, nCause_o : INT, bNutriRatioWarn_o : BOOL, bOk_o : BOOL
r := FC_DL_SludgeBulkingIndexJudge(fSv30 := 1.0, fMlss := 1.0, fFm := 1.0, fBodIn := 1.0, fNIn := 1.0, fSvi => fSvi_o, nTier => nTier_o, nCause => nCause_o, bNutriRatioWarn => bNutriRatioWarn_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fSv30` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fMlss` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fFm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fBodIn` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
