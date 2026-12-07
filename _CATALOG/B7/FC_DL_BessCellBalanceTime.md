# FC_DL_BessCellBalanceTime

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fCapAh` | `REAL` | — |  |
| `fSocMaxPct` | `REAL` | — |  |
| `fSocMinPct` | `REAL` | — |  |
| `fBalA` | `REAL` | — |  |
| `fBalEffPct` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fDeltaAh` | `REAL` | — | 段 1｜需要搬移的电荷量 |
| `fHours` | `REAL` | — | 段 2｜被动均衡时间 |
| `bTooLong` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fDeltaAh_o : REAL, fHours_o : REAL, bTooLong_o : BOOL, bOk_o : BOOL
r := FC_DL_BessCellBalanceTime(fCapAh := 1.0, fSocMaxPct := 1.0, fSocMinPct := 1.0, fBalA := 1.0, fBalEffPct := 1.0, fDeltaAh => fDeltaAh_o, fHours => fHours_o, bTooLong => bTooLong_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fCapAh` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fSocMaxPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fSocMinPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fBalA` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
