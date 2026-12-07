# FB_DL_PharmaFluidBedDryEndpoint

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 《Fluidization Engineering》第 12 章（流化床干燥）、中国药典 2020 版

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rAirKgS` | `REAL` | — |  |
| `rXin` | `REAL` | — |  |
| `rXout` | `REAL` | — |  |
| `rWetKg` | `REAL` | — |  |
| `rLod0` | `REAL` | — |  |
| `rTargetLod` | `REAL` | — |  |
| `rDt` | `REAL` | — |  |
| `bStart` | `BOOL` | — |  |
| `bReset` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLod` | `REAL` | — | 实时含水率 [%] 湿基 |
| `rEvapKgS` | `REAL` | — | 瞬时失水 [kg/s] |
| `rTotalEvapKg` | `REAL` | — | 累计失水 [kg] |
| `rWaterKg` | `REAL` | — | 当前含水量 [kg] |
| `rSolidKg` | `REAL` | — | 干料量 [kg] |
| `bEndpoint` | `BOOL` | — |  |
| `bNoEvap` | `BOOL` | — | 失水速率为 0（风量或含湿差为 0） |
| `bInit` | `BOOL` | — |  |

## 调用示例

```iecst
FB_DL_PharmaFluidBedDryEndpoint_0(rAirKgS := 1.0, rXin := 1.0, rXout := 1.0, rWetKg := 1.0, rLod0 := 1.0, rTargetLod := 1.0, rDt := 1.0, bStart := TRUE, bReset := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rAirKgS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rXin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rXout` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rWetKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
