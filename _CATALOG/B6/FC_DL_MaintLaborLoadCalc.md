# FC_DL_MaintLaborLoadCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 EN 13306 维修术语（工时与负荷）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDemandManH` | `REAL` | — | 待执行工单工时 [人·h] |
| `nPeople` | `INT` | — | 可用人数 |
| `rShiftH` | `REAL` | — | 每人班时 [h] |
| `rAttendance` | `REAL` | — | 出勤率 0~1 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rAvailManH` | `REAL` | — | 可用工时 [人·h] |
| `rLoadPct` | `REAL` | — | 负荷率 [%] |
| `rGapManH` | `REAL` | — | 缺口工时 [人·h]，正=排不下 |
| `nNeedPeople` | `INT` | — | 满足工单所需人数（向上取整） |
| `nVerdict` | `INT` | — | 0 过载(>110) ｜ 1 饱和(90~110) ｜ 2 有余量 |

## 调用示例

```iecst
// 输出需声明同名变量：rAvailManH_o : REAL, rLoadPct_o : REAL, rGapManH_o : REAL, nNeedPeople_o : INT, nVerdict_o : INT
r := FC_DL_MaintLaborLoadCalc(rDemandManH := 1.0, nPeople := 1, rShiftH := 1.0, rAttendance := 1.0, rAvailManH => rAvailManH_o, rLoadPct => rLoadPct_o, rGapManH => rGapManH_o, nNeedPeople => nNeedPeople_o, nVerdict => nVerdict_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rDemandManH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPeople` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rShiftH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAttendance` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
