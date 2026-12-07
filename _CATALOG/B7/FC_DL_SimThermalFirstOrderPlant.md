# FC_DL_SimThermalFirstOrderPlant

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rQw` | `REAL` | — | 净加热功率（W） / |
| `rCjk` | `REAL` | — | 热容（J/K） / |
| `rUawk` | `REAL` | — | 散热系数 UA（W/K） / |
| `rTambC` | `REAL` | — | 环境温度（°C） / |
| `rTprevC` | `REAL` | — | 上拍温度（°C） / |
| `rDtS` | `REAL` | — | 仿真步长（s） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTnextC` | `REAL` | — | 下一拍温度（°C） / |
| `rTauS` | `REAL` | — | 时间常数 C/UA（s） / |
| `rSteadyC` | `REAL` | — | 稳态温度（°C） / |
| `bStable` | `BOOL` | — | 步长满足稳定性 / |

## 调用示例

```iecst
// 输出需声明同名变量：rTnextC_o : REAL, rTauS_o : REAL, rSteadyC_o : REAL, bStable_o : BOOL
r := FC_DL_SimThermalFirstOrderPlant(rQw := 1.0, rCjk := 1.0, rUawk := 1.0, rTambC := 1.0, rTprevC := 1.0, rDtS := 1.0, rTnextC => rTnextC_o, rTauS => rTauS_o, rSteadyC => rSteadyC_o, bStable => bStable_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rQw` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCjk` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rUawk` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTambC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
