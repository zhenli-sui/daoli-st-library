# FC_DL_SimBatchCycleDriver

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rClockS` | `REAL` | — | 仿真时钟（s） / |
| `rCycleS` | `REAL` | — | 整批节拍（s） / |
| `nStations` | `INT` | — | 工位数 / |
| `rDwellPct` | `REAL` | — | 单工位驻留占比（%） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nBatchId` | `DINT` | — | 批次号（从 0 起） / |
| `nStation` | `INT` | — | 当前工位号 1..N / |
| `bDwell` | `BOOL` | — | 驻留中（否则转移） / |
| `rProgressPct` | `REAL` | — | 整批进度（%） / |
| `rStationPhase` | `REAL` | — | 工位内相位（0..1） / |

## 调用示例

```iecst
// 输出需声明同名变量：nBatchId_o : DINT, nStation_o : INT, bDwell_o : BOOL, rProgressPct_o : REAL, rStationPhase_o : REAL
r := FC_DL_SimBatchCycleDriver(rClockS := 1.0, rCycleS := 1.0, nStations := 1, rDwellPct := 1.0, nBatchId => nBatchId_o, nStation => nStation_o, bDwell => bDwell_o, rProgressPct => rProgressPct_o, rStationPhase => rStationPhase_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rClockS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCycleS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nStations` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDwellPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
