# FC_DL_AlarmSequencePatternMine

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISA-18.2-2016 第 8/11/12 章、IEC 62682、EEMUA 191（报警系统绩效）、NAMUR NA 102、ISO 14224（维护数据口径）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aSeq` | `ARRAY[1..32] OF DINT` | — | 报警码序列 / Alarm code sequence |
| `nSeqLen` | `INT` | — | 序列有效长度 / Sequence length |
| `aPattern` | `ARRAY[1..4] OF DINT` | — | 模式串 / Pattern |
| `nPatLen` | `INT` | — | 模式长度 2~4 / Pattern length |
| `fWindowH` | `REAL` | — | 统计窗口 h / Observation window |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nMatchCount` | `INT` | — | 匹配次数 / Match count |
| `fRatePerH` | `REAL` | — | 每小时频度 / Rate per hour |
| `bFrequent` | `BOOL` | — | 高频（>3 次/h） / Frequent pattern |
| `bChainLikely` | `BOOL` | — | 判为因果链（≥3 次且间隔连续） / Likely cause chain |

## 调用示例

```iecst
// 输出需声明同名变量：nMatchCount_o : INT, fRatePerH_o : REAL, bFrequent_o : BOOL, bChainLikely_o : BOOL
r := FC_DL_AlarmSequencePatternMine(aSeq := [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], nSeqLen := 1, aPattern := [1, 1, 1, 1], nPatLen := 1, fWindowH := 1.0, nMatchCount => nMatchCount_o, fRatePerH => fRatePerH_o, bFrequent => bFrequent_o, bChainLikely => bChainLikely_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aSeq` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nSeqLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aPattern` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPatLen` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
