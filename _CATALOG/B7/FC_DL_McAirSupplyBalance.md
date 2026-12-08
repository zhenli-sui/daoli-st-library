# FC_DL_McAirSupplyBalance

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 GB 50029 压缩空气站设计规范耗气量与同时率条款

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nMachines` | `INT` | — | 机台数 |
| `rNlPerMin` | `REAL` | — | 单机耗气 [NL/min] |
| `rSimul` | `REAL` | — | 同时率 |
| `rLeakPct` | `REAL` | — | 泄漏率 [%] |
| `rSupplyNl` | `REAL` | — | 供给 [NL/min] |
| `rTankL` | `REAL` | — | 罐容积 [L] |
| `rWorkBar` | `REAL` | — | 工作压力 [bar] |
| `rMinBar` | `REAL` | — | 最低压力 [bar] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDemandNl` | `REAL` | — | 总需求 [NL/min] |
| `rMarginPct` | `REAL` | — | 余量率 [%] |
| `rBufferSec` | `REAL` | — | 缓冲时间 [s] |

## 调用示例

```iecst
// 输出需声明同名变量：rDemandNl_o : REAL, rMarginPct_o : REAL, rBufferSec_o : REAL
r := FC_DL_McAirSupplyBalance(nMachines := 1, rNlPerMin := 1.0, rSimul := 1.0, rLeakPct := 1.0, rSupplyNl := 1.0, rTankL := 1.0, rWorkBar := 1.0, rMinBar := 1.0, rDemandNl => rDemandNl_o, rMarginPct => rMarginPct_o, rBufferSec => rBufferSec_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nMachines` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rNlPerMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSimul` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLeakPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
