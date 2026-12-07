# FC_DL_FaultDormancyScore

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISO 13374-1 状态监测与诊断数据处理

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nOccur` | `INT` | — | 统计窗口内出现次数 |
| `rWindowH` | `REAL` | — | 统计窗口 [h] |
| `rDutyPct` | `REAL` | — | 故障位活跃占空比 [%]（累计激活时长/窗口） |
| `rMedianGapH` | `REAL` | — | 复现间隔中位数 [h] |
| `rSinceLastH` | `REAL` | — | 距最后一次出现 [h] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nLevel` | `INT` | — | 0 观察 ｜ 1 本班排查（>=60） ｜ 2 立即停线（>=80） |
| `bEscalate` | `BOOL` | — | TRUE = 达到升级阈值 |

## 调用示例

```iecst
// 输出需声明同名变量：nLevel_o : INT, bEscalate_o : BOOL
r := FC_DL_FaultDormancyScore(nOccur := 1, rWindowH := 1.0, rDutyPct := 1.0, rMedianGapH := 1.0, rSinceLastH := 1.0, nLevel => nLevel_o, bEscalate => bEscalate_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nOccur` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rWindowH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDutyPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMedianGapH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
