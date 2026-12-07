# FB_DL_SimTcColdJunctionErr

- 类型：**FB** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60584-1（热电偶分度表，

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bEnable` | `BOOL` | — |  |
| `fMeasC` | `REAL` | — |  |
| `fCjActualC` | `REAL` | — |  |
| `fCjAssumeC` | `REAL` | — |  |
| `fSeebeckUv` | `REAL` | — |  |
| `fUvPerDeg` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fOutC` | `REAL` | — |  |
| `fErrC` | `REAL` | — |  |
| `bCjFault` | `BOOL` | — | 段 4｜故障标记：2 ℃ 以上才报（避免正常波动误报） |
| `bTypeFault` | `BOOL` | — |  |
| `fSpanErrPct` | `REAL` | — | 分度号错的相对误差与绝对温度成正比：在 500 ℃ 处体现为 (ratio−1)×500 |

## 调用示例

```iecst
FB_DL_SimTcColdJunctionErr_0(bEnable := TRUE, fMeasC := 1.0, fCjActualC := 1.0, fCjAssumeC := 1.0, fSeebeckUv := 1.0, fUvPerDeg := 1.0);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `bEnable` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fMeasC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fCjActualC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fCjAssumeC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
