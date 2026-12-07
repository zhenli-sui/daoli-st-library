# FC_DL_DiagRepairVerificationScore

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISO 14224 第 9 章（维修活动与

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `tSinceRepairH` | `REAL` | — | 修复后已观察时长 [h] |
| `tVerifyWindowH` | `REAL` | — | 规定验证窗 [h] |
| `rParamReturnPct` | `REAL` | — | 参数回归基线程度 [%] |
| `nRecurrences` | `INT` | — | 观察期内复发次数 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rScore` | `REAL` | — | 验证评分 0~100 |
| `nVerdict` | `INT` | — | 0 证据不足 ｜ 1 通过 ｜ 2 未通过·复发 |
| `bCanClose` | `BOOL` | — | TRUE = 可关闭工单 |

## 调用示例

```iecst
// 输出需声明同名变量：rScore_o : REAL, nVerdict_o : INT, bCanClose_o : BOOL
r := FC_DL_DiagRepairVerificationScore(tSinceRepairH := 1.0, tVerifyWindowH := 1.0, rParamReturnPct := 1.0, nRecurrences := 1, rScore => rScore_o, nVerdict => nVerdict_o, bCanClose => bCanClose_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `tSinceRepairH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `tVerifyWindowH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rParamReturnPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nRecurrences` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
