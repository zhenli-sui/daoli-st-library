# FB_DL_DiagTestIntervalOpt

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61508-6:2010 附录 B

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLamDuHr` | `REAL` | — |  |
| `rPfdTarget` | `REAL` | — |  |
| `rTestRisk` | `REAL` | — |  |
| `nDetMaxSec` | `DINT` | — |  |
| `bCalc` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `dIntSec` | `DINT` | — |  |
| `rPfdActual` | `REAL` | — | 段 6｜按最终间隔回算 PFDavg（用最终值，不用中间值，保证报告数与建议一致） |
| `bAccept` | `BOOL` | — |  |
| `bValid` | `BOOL` | — |  |
| `bRiskHigh` | `BOOL` | — |  |

## 调用示例

```iecst
FB_DL_DiagTestIntervalOpt_0(rLamDuHr := 1.0, rPfdTarget := 1.0, rTestRisk := 1.0, nDetMaxSec := 1, bCalc := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rLamDuHr` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPfdTarget` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTestRisk` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nDetMaxSec` 边界 | -2147483648 / -1 / 0 / 1 / 2147483647 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
