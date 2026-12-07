# FC_DL_SimSensorFaultScan

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rRawMa` | `REAL` | — | 回路电流（mA） / |
| `rRangeLo` | `REAL` | — | 量程下限（工程量） / |
| `rRangeHi` | `REAL` | — | 量程上限（工程量） / |
| `rLastPv` | `REAL` | — | 上拍 PV（零阶保持用） / |
| `rJumpLim` | `REAL` | — | 允许单拍跳变（工程量） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPv` | `REAL` | — | 工程量 PV / |
| `bWireBreak` | `BOOL` | — | 断线标志 / |
| `bOverRange` | `BOOL` | — | 超量程标志 / |
| `bJump` | `BOOL` | — | 单拍跳变超限 / |
| `nFaultCode` | `INT` | — | 故障码 0 正常 1 断线 2 超量程 3 跳变 / |

## 调用示例

```iecst
// 输出需声明同名变量：rPv_o : REAL, bWireBreak_o : BOOL, bOverRange_o : BOOL, bJump_o : BOOL, nFaultCode_o : INT
r := FC_DL_SimSensorFaultScan(rRawMa := 1.0, rRangeLo := 1.0, rRangeHi := 1.0, rLastPv := 1.0, rJumpLim := 1.0, rPv => rPv_o, bWireBreak => bWireBreak_o, bOverRange => bOverRange_o, bJump => bJump_o, nFaultCode => nFaultCode_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rRawMa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRangeLo` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRangeHi` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLastPv` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
