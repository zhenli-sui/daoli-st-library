# FC_DL_McToolBreakPowerDrop

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 机床切削监控通用判据（主轴功率相对跌落法）、GB/T 17421.1 机床检验通则

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPowerNow` | `REAL` | — | 当前功率 [kW] |
| `rPowerRef` | `REAL` | — | 基准功率 [kW] |
| `rDropRatio` | `REAL` | — | 跌落比例 |
| `nHoldNeed` | `INT` | — | 计数门槛 |
| `rLoadFloor` | `REAL` | — | 负载门限 [kW] |
| `nHoldNow` | `INT` | — | 上周期计数 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDropPct` | `REAL` | — | 跌落 [%] |
| `nHoldOut` | `INT` | — | 更新计数 |
| `bSuspect` | `BOOL` | — | 可疑破损 |

## 调用示例

```iecst
// 输出需声明同名变量：rDropPct_o : REAL, nHoldOut_o : INT, bSuspect_o : BOOL
r := FC_DL_McToolBreakPowerDrop(rPowerNow := 1.0, rPowerRef := 1.0, rDropRatio := 1.0, nHoldNeed := 1, rLoadFloor := 1.0, nHoldNow := 1, rDropPct => rDropPct_o, nHoldOut => nHoldOut_o, bSuspect => bSuspect_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rPowerNow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPowerRef` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDropRatio` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nHoldNeed` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
