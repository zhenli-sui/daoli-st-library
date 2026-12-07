# FC_DL_MaintWindowCapacityFit

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISA-18.2-2016 第 8/11/12 章、IEC 62682、EEMUA 191（报警系统绩效）、NAMUR NA 102、ISO 14224（维护数据口径）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fWindowH` | `REAL` | — | 可用窗口 h / Window length |
| `fMeanJobH` | `REAL` | — | 平均单工时 h / Mean job duration |
| `fStdJobH` | `REAL` | — | 单工时标准差 h / Job duration std |
| `nCrews` | `INT` | — | 并行班组数 / Crew count |
| `fSetupH` | `REAL` | — | 开工准备 h / Setup time |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fAvailHours` | `REAL` | — | 可用工时 h / Available hours |
| `nExpected` | `INT` | — | 期望可完成工单数 / Expected jobs |
| `nConservative` | `INT` | — | P90 保守可完成数 / Conservative jobs |
| `fUtilizationPct` | `REAL` | — | 工时利用率 % / Utilisation |
| `bOverload` | `BOOL` | — | 超排（期望>保守且利用率>95%） / Over-scheduled |

## 调用示例

```iecst
// 输出需声明同名变量：fAvailHours_o : REAL, nExpected_o : INT, nConservative_o : INT, fUtilizationPct_o : REAL, bOverload_o : BOOL
r := FC_DL_MaintWindowCapacityFit(fWindowH := 1.0, fMeanJobH := 1.0, fStdJobH := 1.0, nCrews := 1, fSetupH := 1.0, fAvailHours => fAvailHours_o, nExpected => nExpected_o, nConservative => nConservative_o, fUtilizationPct => fUtilizationPct_o, bOverload => bOverload_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fWindowH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fMeanJobH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fStdJobH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nCrews` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
