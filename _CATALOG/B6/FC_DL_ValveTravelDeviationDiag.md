# FC_DL_ValveTravelDeviationDiag

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCmdPct` | `REAL` | — | 阀位命令（%） / |
| `rFbPct` | `REAL` | — | 阀位反馈（%） / |
| `rDevLimPct` | `REAL` | — | 偏差限值（%） / |
| `nDevCycles` | `DINT` | — | 已连续超限拍数 / |
| `nConfirmCycles` | `DINT` | — | 确认所需拍数 / |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDevPct` | `REAL` | — | 当前偏差（%，带符号） / |
| `bOverLimit` | `BOOL` | — | 本拍超限 / |
| `bConfirmed` | `BOOL` | — | 已确认（超限持续） / |
| `rMaxAbsPct` | `REAL` | — | 绝对偏差 / |

## 调用示例

```iecst
// 输出需声明同名变量：rDevPct_o : REAL, bOverLimit_o : BOOL, bConfirmed_o : BOOL, rMaxAbsPct_o : REAL
r := FC_DL_ValveTravelDeviationDiag(rCmdPct := 1.0, rFbPct := 1.0, rDevLimPct := 1.0, nDevCycles := 1, nConfirmCycles := 1, rDevPct => rDevPct_o, bOverLimit => bOverLimit_o, bConfirmed => bConfirmed_o, rMaxAbsPct => rMaxAbsPct_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rCmdPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFbPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDevLimPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nDevCycles` 边界 | -2147483648 / -1 / 0 / 1 / 2147483647 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
