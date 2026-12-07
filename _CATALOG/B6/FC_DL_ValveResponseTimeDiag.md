# FC_DL_ValveResponseTimeDiag

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rYinfPct` | `REAL` | — | 终值（%） / |
| `rY1Pct` | `REAL` | — | 第一点（%） / |
| `rY2Pct` | `REAL` | — | 第二点（%） / |
| `rT1S` | `REAL` | — | 第一点时刻（s） / |
| `rT2S` | `REAL` | — | 第二点时刻（s） / |
| `rTauLimS` | `REAL` | — | 允许时间常数（s） / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTauS` | `REAL` | — | 时间常数 τ（s） / |
| `rT63S` | `REAL` | — | 63.2% 响应时间（s） / |
| `bValid` | `BOOL` | — | 反解是否有效 / |
| `bSlow` | `BOOL` | — | 响应偏慢 / |

## 调用示例

```iecst
// 输出需声明同名变量：rTauS_o : REAL, rT63S_o : REAL, bValid_o : BOOL, bSlow_o : BOOL
r := FC_DL_ValveResponseTimeDiag(rYinfPct := 1.0, rY1Pct := 1.0, rY2Pct := 1.0, rT1S := 1.0, rT2S := 1.0, rTauLimS := 1.0, rTauS => rTauS_o, rT63S => rT63S_o, bValid => bValid_o, bSlow => bSlow_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rYinfPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rY1Pct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rY2Pct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rT1S` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
