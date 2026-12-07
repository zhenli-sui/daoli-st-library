# FC_DL_MaintPmComplianceCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISO 55001 资产管理（维护计划执行

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nOnTime` | `INT` | — | 按期完成项数 |
| `nOverdue` | `INT` | — | 逾期未完成项数 |
| `nMissed` | `INT` | — | 漏做项数（记录中缺失） |
| `nPlanned` | `INT` | — | 本期计划项数 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCompliancePct` | `REAL` | — | 合规率 [%] |
| `rGapPct` | `REAL` | — | 未达标比例 [%] |
| `nDueCount` | `INT` | — | 应完成项数 |
| `nVerdict` | `INT` | — | 0 整改 ｜ 1 合格 ｜ 2 优秀 |
| `bMissedAlert` | `BOOL` | — | TRUE = 存在漏做项（需查台账） |

## 调用示例

```iecst
// 输出需声明同名变量：rCompliancePct_o : REAL, rGapPct_o : REAL, nDueCount_o : INT, nVerdict_o : INT, bMissedAlert_o : BOOL
r := FC_DL_MaintPmComplianceCalc(nOnTime := 1, nOverdue := 1, nMissed := 1, nPlanned := 1, rCompliancePct => rCompliancePct_o, rGapPct => rGapPct_o, nDueCount => nDueCount_o, nVerdict => nVerdict_o, bMissedAlert => bMissedAlert_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nOnTime` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nOverdue` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nMissed` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPlanned` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
