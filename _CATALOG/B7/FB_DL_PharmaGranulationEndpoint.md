# FB_DL_PharmaGranulationEndpoint

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 《Pharmaceutical Dosage Forms: Tablets》第 3 版 第 1 卷 第 6 章

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTorque` | `REAL` | — |  |
| `rDt` | `REAL` | — |  |
| `nWin` | `INT` | — |  |
| `rSlopeTh` | `REAL` | — |  |
| `rHoldS` | `REAL` | — |  |
| `rOverWetTh` | `REAL` | — |  |
| `bStart` | `BOOL` | — |  |
| `bReset` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rSlopePerMin` | `REAL` | — | 回归斜率 [%/min] |
| `rTorqueRise` | `REAL` | — | 窗口内扭矩增幅 [%] |
| `nSamples` | `INT` | — | 已入窗样本数 |
| `bEndPoint` | `BOOL` | — | 到达终点 |
| `bOverWet` | `BOOL` | — | 过湿风险 |
| `bReady` | `BOOL` | — | 已有足够样本可判 |

## 调用示例

```iecst
FB_DL_PharmaGranulationEndpoint_0(rTorque := 1.0, rDt := 1.0, nWin := 1, rSlopeTh := 1.0, rHoldS := 1.0, rOverWetTh := 1.0, bStart := TRUE, bReset := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rTorque` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDt` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nWin` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSlopeTh` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
