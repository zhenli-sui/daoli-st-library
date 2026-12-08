# FC_DL_McRigidTappingSync

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 GB/T 193 螺纹基本牙型、机床刚性攻丝（同步攻丝）主轴进给同步通用规程

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPitch` | `REAL` | — | 螺距 [mm] |
| `rRpm` | `REAL` | — | 转速 [rpm] |
| `rFeedMmMin` | `REAL` | — | 实际进给 [mm/min] |
| `rDepthMm` | `REAL` | — | 深度 [mm] |
| `rAccumPitch` | `REAL` | — | 圈数（0=自动） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rFeedIdeal` | `REAL` | — | 理论进给 [mm/min] |
| `rErrPct` | `REAL` | — | 误差 [%] |
| `rPitchDev` | `REAL` | — | 每转偏差 [mm] |
| `bSyncOk` | `BOOL` | — | 合格 |

## 调用示例

```iecst
// 输出需声明同名变量：rFeedIdeal_o : REAL, rErrPct_o : REAL, rPitchDev_o : REAL, bSyncOk_o : BOOL
r := FC_DL_McRigidTappingSync(rPitch := 1.0, rRpm := 1.0, rFeedMmMin := 1.0, rDepthMm := 1.0, rAccumPitch := 1.0, rFeedIdeal => rFeedIdeal_o, rErrPct => rErrPct_o, rPitchDev => rPitchDev_o, bSyncOk => bSyncOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rPitch` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRpm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFeedMmMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDepthMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
