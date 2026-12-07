# FC_DL_AlarmFatigueIndexCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ISA-18.2-2016 第 8/11/12 章、IEC 62682、EEMUA 191（报警系统绩效）、NAMUR NA 102、ISO 14224（维护数据口径）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fAlarmCount` | `REAL` | — | 班次报警总数 / Alarm count in shift |
| `fShiftHours` | `REAL` | — | 班次时长 h / Shift length |
| `nOperators` | `INT` | — | 在岗操作员数 / Operator count |
| `fMedianAckS` | `REAL` | — | 中位确认时延 s / Median ack delay |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `fPerHourPerOp` | `REAL` | — | 每人每小时报警数 / Alarms per hour per operator |
| `fFatigueIndex` | `REAL` | — | 疲劳指数 0~100 / Fatigue index |
| `bRateHigh` | `BOOL` | — | 速率超载（>6/h） / Rate overload |
| `bOverloaded` | `BOOL` | — | 综合超载（F>60） / Overloaded |

## 调用示例

```iecst
// 输出需声明同名变量：fPerHourPerOp_o : REAL, fFatigueIndex_o : REAL, bRateHigh_o : BOOL, bOverloaded_o : BOOL
r := FC_DL_AlarmFatigueIndexCalc(fAlarmCount := 1.0, fShiftHours := 1.0, nOperators := 1, fMedianAckS := 1.0, fPerHourPerOp => fPerHourPerOp_o, fFatigueIndex => fFatigueIndex_o, bRateHigh => bRateHigh_o, bOverloaded => bOverloaded_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `fAlarmCount` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fShiftHours` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nOperators` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `fMedianAckS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
