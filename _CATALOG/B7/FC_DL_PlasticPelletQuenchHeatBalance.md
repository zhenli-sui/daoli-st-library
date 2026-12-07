# FC_DL_PlasticPelletQuenchHeatBalance

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <水下切粒系统操作手册> 第 4 节水温与产量匹配 与 <传热学> 水比热

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rOutKgH` | `REAL` | — | 产量 [kg/h] |
| `rCpKjKgK` | `REAL` | — | 熔体比热 [kJ/(kg·K)] |
| `rMeltC` | `REAL` | — | 熔温 [°C] |
| `rWaterInC` | `REAL` | — | 进水温度 [°C] |
| `rWaterOutC` | `REAL` | — | 回水温度 [°C] |
| `rWaterM3H` | `REAL` | — | 水流量 [m3/h] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rNeedKw` | `REAL` | — | 需带走热功率 [kW] |
| `rGotKw` | `REAL` | — | 实际带走热功率 [kW] |
| `bAdequate` | `BOOL` | — | TRUE = 换热充足 |

## 调用示例

```iecst
// 输出需声明同名变量：rNeedKw_o : REAL, rGotKw_o : REAL, bAdequate_o : BOOL
r := FC_DL_PlasticPelletQuenchHeatBalance(rOutKgH := 1.0, rCpKjKgK := 1.0, rMeltC := 1.0, rWaterInC := 1.0, rWaterOutC := 1.0, rWaterM3H := 1.0, rNeedKw => rNeedKw_o, rGotKw => rGotKw_o, bAdequate => bAdequate_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rOutKgH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCpKjKgK` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMeltC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rWaterInC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
