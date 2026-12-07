# FB_DL_PharmaBlisterSealWindow

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 《Packaging Technology》第 9 章（热封机理与工艺窗口）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTemp` | `REAL` | — |  |
| `rPressure` | `REAL` | — |  |
| `rDwell` | `REAL` | — |  |
| `nMaterial` | `INT` | — |  |
| `bRunning` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bInWindow` | `BOOL` | — |  |
| `nReason` | `INT` | — | 0=窗内 1=温度越界 2=压力越界 3=停留越界 4=材质无效 |
| `rMargin` | `REAL` | — | 归一化裕度，窗内 0..0.5，窗外为负 |
| `rTempLo` | `REAL` | — | 段 1｜按材质取窗口（材质无效时不沿用上一次的窗口，直接报 4） |
| `rTempHi` | `REAL` | — |  |
| `rPrLo` | `REAL` | — |  |
| `rPrHi` | `REAL` | — |  |
| `rDwLo` | `REAL` | — |  |
| `rDwHi` | `REAL` | — |  |

## 调用示例

```iecst
FB_DL_PharmaBlisterSealWindow_0(rTemp := 1.0, rPressure := 1.0, rDwell := 1.0, nMaterial := 1, bRunning := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rTemp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPressure` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDwell` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nMaterial` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
