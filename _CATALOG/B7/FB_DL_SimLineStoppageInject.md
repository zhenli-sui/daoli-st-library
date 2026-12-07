# FB_DL_SimLineStoppageInject

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — | 使能 / |
| `rDtS` | `REAL` | — | 步长（s） / |
| `rMtbfS` | `REAL` | — | 平均无故障时间（s） / |
| `rRepairS` | `REAL` | — | 平均修复时间（s） / |
| `nReason` | `INT` | — | 停机原因码（1 换型 2 缺料 3 故障 4 质量） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bRunning` | `BOOL` | — | 产线运行中 / |
| `nStopCount` | `DINT` | — | 累计停线次数 / |
| `rDownS` | `REAL` | — | 累计停机时长（s） / |
| `rAvail` | `REAL` | — | 可用率（%） / |
| `nCurReason` | `INT` | — | 本次停机原因码 / |

## 调用示例

```iecst
FB_DL_SimLineStoppageInject_0(bEnable := TRUE, rDtS := 1.0, rMtbfS := 1.0, rRepairS := 1.0, nReason := 1);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDtS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMtbfS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRepairS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
