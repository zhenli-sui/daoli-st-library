# FC_DL_SemiCpBinSummary

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；SEMI M1、JEDEC JESD47（可靠性抽检）、SEMI E10（良率口径）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nBins` | `INT` | — |  |
| `aCnt` | `ARRAY[0..15] OF INT` | — |  |
| `nGoodBin` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nTotal` | `INT` | — |  |
| `fYieldPct` | `REAL` | — |  |
| `nTopBadIdx` | `INT` | — |  |
| `fTopBadPct` | `REAL` | — |  |
| `bLowYield` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：nTotal_o : INT, fYieldPct_o : REAL, nTopBadIdx_o : INT, fTopBadPct_o : REAL, bLowYield_o : BOOL, bOk_o : BOOL
r := FC_DL_SemiCpBinSummary(nBins := 1, aCnt := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], nGoodBin := 1, nTotal => nTotal_o, fYieldPct => fYieldPct_o, nTopBadIdx => nTopBadIdx_o, fTopBadPct => fTopBadPct_o, bLowYield => bLowYield_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nBins` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aCnt` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nGoodBin` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
