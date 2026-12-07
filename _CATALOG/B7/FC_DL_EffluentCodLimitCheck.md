# FC_DL_EffluentCodLimitCheck

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB 18918《城镇污水处理厂

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fCod` | `REAL` | — |  |
| `fNh3` | `REAL` | — |  |
| `fTp` | `REAL` | — |  |
| `fCodLim` | `REAL` | — |  |
| `fNh3Lim` | `REAL` | — |  |
| `fTpLim` | `REAL` | — |  |
| `fCodRate` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fCodMargin` | `REAL` | — | 段 2｜三项裕度（%） |
| `fNh3Margin` | `REAL` | — |  |
| `fTpMargin` | `REAL` | — |  |
| `fMinMargin` | `REAL` | — | 段 3｜最紧项：取最小裕度 |
| `nWorstItem` | `INT` | — |  |
| `fHoursToLimit` | `REAL` | — | 已超或未在恶化，不给虚假的倒计时 |
| `nTier` | `INT` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fCodMargin_o : REAL, fNh3Margin_o : REAL, fTpMargin_o : REAL, fMinMargin_o : REAL, nWorstItem_o : INT, fHoursToLimit_o : REAL, nTier_o : INT, bOk_o : BOOL
r := FC_DL_EffluentCodLimitCheck(fCod := 1.0, fNh3 := 1.0, fTp := 1.0, fCodLim := 1.0, fNh3Lim := 1.0, fTpLim := 1.0, fCodRate := 1.0, fCodMargin => fCodMargin_o, fNh3Margin => fNh3Margin_o, fTpMargin => fTpMargin_o, fMinMargin => fMinMargin_o, nWorstItem => nWorstItem_o, fHoursToLimit => fHoursToLimit_o, nTier => nTier_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fCod` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fNh3` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fTp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fCodLim` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
