# FB_DL_SimRotaryDryerMoisture

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 《干燥技术手册》（化学工业出版社）第 3 章 物料与热量衡算、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rWetKgS` | `REAL` | — |  |
| `rWin` | `REAL` | — |  |
| `rAirKgS` | `REAL` | — |  |
| `rCpAir` | `REAL` | — |  |
| `rTin` | `REAL` | — |  |
| `rTout` | `REAL` | — |  |
| `rLatent` | `REAL` | — |  |
| `rLossFrac` | `REAL` | — |  |
| `rWoutMax` | `REAL` | — |  |
| `rW0` | `REAL` | — |  |
| `rDt` | `REAL` | — |  |
| `bReset` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rWout` | `REAL` | — | 出口湿基含水率 |
| `rEvapKgS` | `REAL` | — | 蒸发速率 [kg/s] |
| `rTotalEvapKg` | `REAL` | — | 累计蒸发 [kg] |
| `rQkw` | `REAL` | — | 有效传热功率 [kW] |
| `bWetOutOfSpec` | `BOOL` | — |  |
| `bNoDrive` | `BOOL` | — | 无传热温差 |

## 调用示例

```iecst
FB_DL_SimRotaryDryerMoisture_0(rWetKgS := 1.0, rWin := 1.0, rAirKgS := 1.0, rCpAir := 1.0, rTin := 1.0, rTout := 1.0, rLatent := 1.0, rLossFrac := 1.0, rWoutMax := 1.0, rW0 := 1.0, rDt := 1.0, bReset := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rWetKgS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rWin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAirKgS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCpAir` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
