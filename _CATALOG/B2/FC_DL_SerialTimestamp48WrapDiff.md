# FC_DL_SerialTimestamp48WrapDiff

- 类型：**FC** ｜ 子库：DL_MathData ｜ 主题桶：B2 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据IEEE 1588-2019（PTP 时间戳格式与 48 位秒域）、IEC 61131-3 第 2 版 6.5.1（整型运算与借位）、IEC 60870-5-4（时标编码）、GB/T 26831（社区能源计量抄收系统协议）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nPrevHi` | `INT` | — |  |
| `nPrevMid` | `INT` | — |  |
| `nPrevLo` | `INT` | — |  |
| `nNowHi` | `INT` | — |  |
| `nNowMid` | `INT` | — |  |
| `nNowLo` | `INT` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fDeltaUs` | `REAL` | — | 段 3｜合成微秒与秒 |
| `fDeltaS` | `REAL` | — |  |
| `bWrapped` | `BOOL` | — |  |
| `bTooFar` | `BOOL` | — |  |
| `bOk` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：fDeltaUs_o : REAL, fDeltaS_o : REAL, bWrapped_o : BOOL, bTooFar_o : BOOL, bOk_o : BOOL
r := FC_DL_SerialTimestamp48WrapDiff(nPrevHi := 1, nPrevMid := 1, nPrevLo := 1, nNowHi := 1, nNowMid := 1, nNowLo := 1, fDeltaUs => fDeltaUs_o, fDeltaS => fDeltaS_o, bWrapped => bWrapped_o, bTooFar => bTooFar_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nPrevHi` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPrevMid` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPrevLo` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nNowHi` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
