# FC_DL_SemiBakePlateTempSpread

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；SEMI S2（设备安全）不适用；SEMI M1 与 IRDS 对 1X nm 节点烘烤均匀性 ≤±1.0 °C

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nPts` | `INT` | — |  |
| `aTemp` | `ARRAY[0..8] OF REAL` | — |  |
| `fRangeLim` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fRange` | `REAL` | — |  |
| `fMean` | `REAL` | — |  |
| `fSigma` | `REAL` | — |  |
| `bUniform` | `BOOL` | — | 混用一个布尔会让调用方无法区分“数据坏”和“温度不均”（R146 自审修正） |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fRange_o : REAL, fMean_o : REAL, fSigma_o : REAL, bUniform_o : BOOL, bOk_o : BOOL
r := FC_DL_SemiBakePlateTempSpread(nPts := 1, aTemp := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], fRangeLim := 1.0, fRange => fRange_o, fMean => fMean_o, fSigma => fSigma_o, bUniform => bUniform_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nPts` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aTemp` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fRangeLim` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
