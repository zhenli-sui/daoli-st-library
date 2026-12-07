# FC_DL_DiagFaultCodeReportLatencyCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 62439（工业通信网络的

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aDetectTsMs` | `ARRAY[0..7] OF DWORD` | — | 检测时刻 [ms] |
| `aReportTsMs` | `ARRAY[0..7] OF DWORD` | — | 上报时刻 [ms] |
| `rBudgetMs` | `REAL` | — | 允许时延 [ms] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rAvgMs` | `REAL` | — | 平均时延 [ms] |
| `rMaxMs` | `REAL` | — | 最大时延 [ms] |
| `nOverCount` | `INT` | — | 超预算样本数 |
| `nValidCount` | `INT` | — | 有效样本数 |
| `bLinkSuspect` | `BOOL` | — | TRUE = 判为链路性问题 |
| `nLevel` | `INT` | — | 0 正常 ｜ 1 关注 ｜ 2 链路可疑 |

## 调用示例

```iecst
// 输出需声明同名变量：rAvgMs_o : REAL, rMaxMs_o : REAL, nOverCount_o : INT, nValidCount_o : INT, bLinkSuspect_o : BOOL, nLevel_o : INT
r := FC_DL_DiagFaultCodeReportLatencyCalc(aDetectTsMs := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], aReportTsMs := [16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01, 16#01], rBudgetMs := 1.0, rAvgMs => rAvgMs_o, rMaxMs => rMaxMs_o, nOverCount => nOverCount_o, nValidCount => nValidCount_o, bLinkSuspect => bLinkSuspect_o, nLevel => nLevel_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aDetectTsMs` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aReportTsMs` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rBudgetMs` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
