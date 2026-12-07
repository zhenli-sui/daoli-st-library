# FC_DL_DistTransformerLoadFactorCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60076-7:2018（油浸式电力变压器

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rRatedKva` | `REAL` | — | 额定容量 [kVA] / rated capacity |
| `rLoadKw` | `REAL` | — | 当前有功 [kW] / active power |
| `rLoadKvar` | `REAL` | — | 当前无功 [kvar] / reactive power |
| `rAmbientC` | `REAL` | — | 环境温度 [degC] / ambient temperature |
| `rTopOilC` | `REAL` | — | 实测顶层油温 [degC]，< -99 表示无油温表 / measured top-oil |
| `rLossRatio` | `REAL` | — | 负载损耗/空载损耗比 R，ONAN 典型 5~8 / loss ratio |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rApparentKva` | `REAL` | — | 视在容量 [kVA] |
| `rLoadingPct` | `REAL` | — | 负载率 [%] |
| `rHotSpotC` | `REAL` | — | 估算热点温度 [degC] |
| `rTimeToLimitMin` | `REAL` | — | 距 110 degC 热点剩余时间 [min]，-1 = 稳态不超限 |
| `bOverload` | `BOOL` | — | TRUE = 负载率超过 100% |
| `nThermalLevel` | `INT` | — | 0 正常 ｜ 1 注意(>105) ｜ 2 告警(>=110) |

## 调用示例

```iecst
// 输出需声明同名变量：rApparentKva_o : REAL, rLoadingPct_o : REAL, rHotSpotC_o : REAL, rTimeToLimitMin_o : REAL, bOverload_o : BOOL, nThermalLevel_o : INT
r := FC_DL_DistTransformerLoadFactorCalc(rRatedKva := 1.0, rLoadKw := 1.0, rLoadKvar := 1.0, rAmbientC := 1.0, rTopOilC := 1.0, rLossRatio := 1.0, rApparentKva => rApparentKva_o, rLoadingPct => rLoadingPct_o, rHotSpotC => rHotSpotC_o, rTimeToLimitMin => rTimeToLimitMin_o, bOverload => bOverload_o, nThermalLevel => nThermalLevel_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rRatedKva` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLoadKw` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLoadKvar` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAmbientC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
