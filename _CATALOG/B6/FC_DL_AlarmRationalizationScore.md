# FC_DL_AlarmRationalizationScore

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISA-18.2-2016 第 9 章

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nRepeat` | `INT` | — |  |
| `nActionPct` | `INT` | — |  |
| `nEffectPct` | `INT` | — |  |
| `bSafetyTag` | `BOOL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nScore` | `INT` | — |  |
| `nRepeatPen` | `INT` | — | 直接封顶，省一次乘法溢出风险 |
| `nActionPen` | `INT` | — | 段 4｜无操作扣分：比例越低扣越多，封顶 30（×6÷10 避免实数运算） |
| `nEffectPen` | `INT` | — | 段 5｜无后果扣分：同口径；后果才是报警存在的理由 |
| `nVerdict` | `INT` | — | KEEP |

## 调用示例

```iecst
// 输出需声明同名变量：nScore_o : INT, nRepeatPen_o : INT, nActionPen_o : INT, nEffectPen_o : INT, nVerdict_o : INT
r := FC_DL_AlarmRationalizationScore(nRepeat := 1, nActionPct := 1, nEffectPct := 1, bSafetyTag := TRUE, nScore => nScore_o, nRepeatPen => nRepeatPen_o, nActionPen => nActionPen_o, nEffectPen => nEffectPen_o, nVerdict => nVerdict_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nRepeat` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nActionPct` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nEffectPct` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `bSafetyTag` 边界 | FALSE / TRUE | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
