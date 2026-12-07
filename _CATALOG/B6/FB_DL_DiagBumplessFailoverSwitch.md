# FB_DL_DiagBumplessFailoverSwitch

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 61511-1 第 11 章（传感器冗余

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPrimary` | `REAL` | — |  |
| `rSecondary` | `REAL` | — |  |
| `bPrimaryFault` | `BOOL` | — |  |
| `bSecondaryFault` | `BOOL` | — |  |
| `rMaxRate` | `REAL` | — |  |
| `rTrackBand` | `REAL` | — |  |
| `tScanS` | `REAL` | — |  |
| `tStable` | `TIME` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rOut` | `REAL` | — |  |
| `nSource` | `INT` | — | 主表故障但未稳定、副表也故障 |
| `bHold` | `BOOL` | — | 段 4｜选择目标与直跟/过渡判定 |
| `bBothFault` | `BOOL` | — |  |

## 调用示例

```iecst
FB_DL_DiagBumplessFailoverSwitch_0(rPrimary := 1.0, rSecondary := 1.0, bPrimaryFault := TRUE, bSecondaryFault := TRUE, rMaxRate := 1.0, rTrackBand := 1.0, tScanS := 1.0, tStable := T#100ms);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rPrimary` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSecondary` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bPrimaryFault` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bSecondaryFault` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
