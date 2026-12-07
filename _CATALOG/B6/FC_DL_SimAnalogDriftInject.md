# FC_DL_SimAnalogDriftInject

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61131-3 仿真建模惯例、IEEE 1588 时钟同步语义（链路时序）、NAMUR NE 43（4-20 mA 故障电流带）、VDI/VDE 3845（阀门执行器）、ISO 13849-1 附录（MTBF/MTTR 可用度）、ASM/ISA-88 批次节拍模型

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTrueVal` | `REAL` | — | 真值（工程量） / |
| `rGainErrPct` | `REAL` | — | 增益误差（%） / |
| `rZeroDrift` | `REAL` | — | 零点漂移（工程量） / |
| `rNoiseAmp` | `REAL` | — | 噪声幅值（工程量） / |
| `rClockS` | `REAL` | — | 仿真时钟（s） / |
| `rNoiseHz` | `REAL` | — | 噪声频率（Hz） / |
| `rSpanFs` | `REAL` | — | 满量程跨度（工程量） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rMeas` | `REAL` | — | 测量值 / |
| `rErrPctFs` | `REAL` | — | 误差（%FS） / |
| `bOutOfTol` | `BOOL` | — | 超差 / |
| `rNoiseNow` | `REAL` | — | 本拍噪声分量 / |

## 调用示例

```iecst
// 输出需声明同名变量：rMeas_o : REAL, rErrPctFs_o : REAL, bOutOfTol_o : BOOL, rNoiseNow_o : REAL
r := FC_DL_SimAnalogDriftInject(rTrueVal := 1.0, rGainErrPct := 1.0, rZeroDrift := 1.0, rNoiseAmp := 1.0, rClockS := 1.0, rNoiseHz := 1.0, rSpanFs := 1.0, rMeas => rMeas_o, rErrPctFs => rErrPctFs_o, bOutOfTol => bOutOfTol_o, rNoiseNow => rNoiseNow_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rTrueVal` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rGainErrPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rZeroDrift` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rNoiseAmp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
