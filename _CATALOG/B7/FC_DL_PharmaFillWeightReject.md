# FC_DL_PharmaFillWeightReject

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 中国药典 2020 版 通则 0102（注射剂装量检查）、GMP 附录 1 无菌药品

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTarget` | `REAL` | — |  |
| `rActual` | `REAL` | — |  |
| `rTolPct` | `REAL` | — |  |
| `rWarnPct` | `REAL` | — |  |
| `nTrendN` | `INT` | — |  |
| `bEnable` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDevPct` | `REAL` | — |  |
| `nDir` | `INT` | — | 1=偏重 -1=偏轻 0=在预警带内 |
| `bReject` | `BOOL` | — |  |
| `bWarn` | `BOOL` | — |  |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：rDevPct_o : REAL, nDir_o : INT, bReject_o : BOOL, bWarn_o : BOOL, bValid_o : BOOL
r := FC_DL_PharmaFillWeightReject(rTarget := 1.0, rActual := 1.0, rTolPct := 1.0, rWarnPct := 1.0, nTrendN := 1, bEnable := TRUE, rDevPct => rDevPct_o, nDir => nDir_o, bReject => bReject_o, bWarn => bWarn_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rTarget` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rActual` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTolPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rWarnPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
