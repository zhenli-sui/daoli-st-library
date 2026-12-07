# FC_DL_SolenoidCoilHealthDiag

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rVoltV` | `REAL` | — | 线圈电压（V DC） / |
| `rAmpA` | `REAL` | — | 线圈电流（A） / |
| `rTempC` | `REAL` | — | 线圈温度（°C） / |
| `rR0Ohm` | `REAL` | — | 铭牌 25 °C 阻值（Ω） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rRohm` | `REAL` | — | 实测阻值（Ω） / |
| `rR25Ohm` | `REAL` | — | 折算 25 °C 阻值（Ω） / |
| `rDevPct` | `REAL` | — | 对铭牌偏差（%） / |
| `nState` | `INT` | — | 0 正常 1 开路 2 短路 / |

## 调用示例

```iecst
// 输出需声明同名变量：rRohm_o : REAL, rR25Ohm_o : REAL, rDevPct_o : REAL, nState_o : INT
r := FC_DL_SolenoidCoilHealthDiag(rVoltV := 1.0, rAmpA := 1.0, rTempC := 1.0, rR0Ohm := 1.0, rRohm => rRohm_o, rR25Ohm => rR25Ohm_o, rDevPct => rDevPct_o, nState => nState_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rVoltV` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAmpA` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTempC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rR0Ohm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
