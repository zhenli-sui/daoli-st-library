# FC_DL_PortQuayCraneSwayAngle

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <岸桥起重机电气控制系统> 第 6 节防摇控制 与 <起重机动载系数> 单摆模型

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rRopeLenM` | `REAL` | — | 绳长 [m] |
| `rTrolleyAcc` | `REAL` | — | 小车加速度 [m/s2] |
| `rGravity` | `REAL` | — | 重力加速度 [m/s2] |
| `rDampRatio` | `REAL` | — | 阻尼比 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPeriodS` | `REAL` | — | 摆动周期 [s] |
| `rGain` | `REAL` | — | 防摇前馈增益 |
| `bShortRope` | `BOOL` | — | TRUE = 绳长 <3 m，防摇效果显著变差 |

## 调用示例

```iecst
// 输出需声明同名变量：rPeriodS_o : REAL, rGain_o : REAL, bShortRope_o : BOOL
r := FC_DL_PortQuayCraneSwayAngle(rRopeLenM := 1.0, rTrolleyAcc := 1.0, rGravity := 1.0, rDampRatio := 1.0, rPeriodS => rPeriodS_o, rGain => rGain_o, bShortRope => bShortRope_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rRopeLenM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTrolleyAcc` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rGravity` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDampRatio` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
