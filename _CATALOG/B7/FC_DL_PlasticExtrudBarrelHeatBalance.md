# FC_DL_PlasticExtrudBarrelHeatBalance

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <塑料挤出机设计手册> 第 4 章机筒加热功率与

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rMassFlowKgH` | `REAL` | — | 产量 [kg/h] |
| `rCpKjKgK` | `REAL` | — | 熔体比热 [kJ/(kg·K)] |
| `rMeltDeltaK` | `REAL` | — | 设定熔温-进料温度 [K] |
| `rBarrelMassKg` | `REAL` | — | 机筒折算质量 [kg] |
| `rBarrelLossW` | `REAL` | — | 自然散热 [W] |
| `rShearHeatW` | `REAL` | — | 剪切自生热 [W] |
| `rHeaterKw` | `REAL` | — | 加热器额定 [kW] |
| `rHeatupS` | `REAL` | — | 开机升温目标时间 [s] |
| `rTempGapK` | `REAL` | — | 当前温度距设定 [K] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rNeedKw` | `REAL` | — | 稳态所需加热功率 [kW] |
| `rLoadPct` | `REAL` | — | 加热器负载率 [%] |
| `rReachS` | `REAL` | — | 达到设定还需时间 [s]，-1 表示达不到 |
| `bHeaterSat` | `BOOL` | — | TRUE = 加热器功率饱和，缺口存在 |

## 调用示例

```iecst
// 输出需声明同名变量：rNeedKw_o : REAL, rLoadPct_o : REAL, rReachS_o : REAL, bHeaterSat_o : BOOL
r := FC_DL_PlasticExtrudBarrelHeatBalance(rMassFlowKgH := 1.0, rCpKjKgK := 1.0, rMeltDeltaK := 1.0, rBarrelMassKg := 1.0, rBarrelLossW := 1.0, rShearHeatW := 1.0, rHeaterKw := 1.0, rHeatupS := 1.0, rTempGapK := 1.0, rNeedKw => rNeedKw_o, rLoadPct => rLoadPct_o, rReachS => rReachS_o, bHeaterSat => bHeaterSat_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rMassFlowKgH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCpKjKgK` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMeltDeltaK` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rBarrelMassKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
