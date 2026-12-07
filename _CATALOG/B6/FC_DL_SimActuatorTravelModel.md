# FC_DL_SimActuatorTravelModel

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCmdPct` | `REAL` | — | 位置命令（%） / |
| `rPosFbPct` | `REAL` | — | 当前反馈位置（%） / |
| `rRatePctS` | `REAL` | — | 最大行程速率（%/s） / |
| `rDtS` | `REAL` | — | 仿真步长（s） / |
| `rDeadbandPct` | `REAL` | — | 死区（%） / |
| `rMinPct` | `REAL` | — | 机械下限（%） / |
| `rMaxPct` | `REAL` | — | 机械上限（%） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPosOutPct` | `REAL` | — | 下一拍位置（%） / |
| `bSaturated` | `BOOL` | — | 命令越机械限 / |
| `bInDeadband` | `BOOL` | — | 位于死区内 / |
| `rStepPct` | `REAL` | — | 本拍行程量（%） / |

## 调用示例

```iecst
// 输出需声明同名变量：rPosOutPct_o : REAL, bSaturated_o : BOOL, bInDeadband_o : BOOL, rStepPct_o : REAL
r := FC_DL_SimActuatorTravelModel(rCmdPct := 1.0, rPosFbPct := 1.0, rRatePctS := 1.0, rDtS := 1.0, rDeadbandPct := 1.0, rMinPct := 1.0, rMaxPct := 1.0, rPosOutPct => rPosOutPct_o, bSaturated => bSaturated_o, bInDeadband => bInDeadband_o, rStepPct => rStepPct_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rCmdPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPosFbPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRatePctS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDtS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
