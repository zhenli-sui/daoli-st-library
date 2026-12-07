# FC_DL_SemiBoardTestRetestDelta

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；JEDEC JESD47、SEMI E10、IPC-9262（测试与返修统计）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nTotal` | `INT` | — |  |
| `nFirstPass` | `INT` | — |  |
| `nFinalPass` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fFpyPct` | `REAL` | — |  |
| `fRtyPct` | `REAL` | — |  |
| `fDeltaPct` | `REAL` | — |  |
| `nRescued` | `INT` | — |  |
| `bDataBad` | `BOOL` | — | 计数关系矛盾：置 bDataBad 并返回 FALSE，不给看似合理的百分比 |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fFpyPct_o : REAL, fRtyPct_o : REAL, fDeltaPct_o : REAL, nRescued_o : INT, bDataBad_o : BOOL, bOk_o : BOOL
r := FC_DL_SemiBoardTestRetestDelta(nTotal := 1, nFirstPass := 1, nFinalPass := 1, fFpyPct => fFpyPct_o, fRtyPct => fRtyPct_o, fDeltaPct => fDeltaPct_o, nRescued => nRescued_o, bDataBad => bDataBad_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nTotal` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nFirstPass` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nFinalPass` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
