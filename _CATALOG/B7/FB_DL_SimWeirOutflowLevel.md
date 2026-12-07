# FB_DL_SimWeirOutflowLevel

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISO 1438:2017（V 形堰与矩形堰流量公式）、USBR《Water Measurement

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rQin` | `REAL` | — |  |
| `rArea` | `REAL` | — |  |
| `bVNotch` | `BOOL` | — |  |
| `rWeirWidth` | `REAL` | — |  |
| `rCoef` | `REAL` | — |  |
| `rDt` | `REAL` | — |  |
| `rHMax` | `REAL` | — |  |
| `rV0` | `REAL` | — |  |
| `bReset` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rH` | `REAL` | — | 液位/堰上水头 [m] |
| `rQout` | `REAL` | — | 出流 [m³/h] |
| `rV` | `REAL` | — | 持液体积 [m³] |
| `bOverflow` | `BOOL` | — |  |
| `bDry` | `BOOL` | — |  |

## 调用示例

```iecst
FB_DL_SimWeirOutflowLevel_0(rQin := 1.0, rArea := 1.0, bVNotch := TRUE, rWeirWidth := 1.0, rCoef := 1.0, rDt := 1.0, rHMax := 1.0, rV0 := 1.0, bReset := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rQin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rArea` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bVNotch` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rWeirWidth` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
