# FB_DL_SimFopdtPlant

- 类型：**FB** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 Seborg《Process Dynamics and Control》第 5、6 章（FOPDT 与 ZOH

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rU` | `REAL` | — |  |
| `rDt` | `REAL` | — |  |
| `rGain` | `REAL` | — |  |
| `rTau` | `REAL` | — |  |
| `rDeadTime` | `REAL` | — |  |
| `nDelayMax` | `INT` | — |  |
| `rY0` | `REAL` | — |  |
| `bEnable` | `BOOL` | — |  |
| `bReset` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rY` | `REAL` | — | 对象输出 |
| `rYss` | `REAL` | — | 稳态预测 K·u（无滞后） |
| `rUDelayed` | `REAL` | — | 实际参与计算的延迟后输入 |
| `nDelayUsed` | `INT` | — | 生效延迟拍数 d |
| `bSettled` | `BOOL` | — | 已进入 ±2% 稳态带 |
| `bCapWarn` | `BOOL` | — | 缓冲容量不足，延迟被截断 |
| `bParamErr` | `BOOL` | — | rDt<=0 或 rTau<=0，本拍不更新 |

## 调用示例

```iecst
FB_DL_SimFopdtPlant_0(rU := 1.0, rDt := 1.0, rGain := 1.0, rTau := 1.0, rDeadTime := 1.0, nDelayMax := 1, rY0 := 1.0, bEnable := TRUE, bReset := TRUE);
// 每扫描周期无条件调用（R7）
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rU` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDt` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rGain` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTau` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
