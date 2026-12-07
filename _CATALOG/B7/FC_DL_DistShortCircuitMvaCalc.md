# FC_DL_DistShortCircuitMvaCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60909-0:2016（等效电压源法、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rSysMva` | `REAL` | — | 上级系统短路容量 [MVA]，0 = 无穷大电源 |
| `rTrafoKva` | `REAL` | — | 变压器容量 [kVA] |
| `rTrafoUkPct` | `REAL` | — | 阻抗电压 [%] |
| `rLineKm` | `REAL` | — | 线路长度 [km] |
| `rLineROhmKm` | `REAL` | — | 线路电阻 [Ohm/km] |
| `rLineXOhmKm` | `REAL` | — | 线路电抗 [Ohm/km] |
| `rVnomKv` | `REAL` | — | 低压侧额定电压 [kV] |
| `rBreakerKa` | `REAL` | — | 断路器额定短路开断电流 [kA] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rZtotalOhm` | `REAL` | — | 总短路阻抗模 [Ohm] |
| `rIkKa` | `REAL` | — | 三相短路电流初值 Ik" [kA] |
| `rPeakKa` | `REAL` | — | 峰值短路电流 ip [kA] |
| `rScMva` | `REAL` | — | 短路容量 [MVA] |
| `bBreakerAdequate` | `BOOL` | — | TRUE = 开断能力足够 |
| `bThermalOk` | `BOOL` | — | TRUE = 峰值未超断路器额定峰值（2.5 倍 Ik 惯例） |

## 调用示例

```iecst
// 输出需声明同名变量：rZtotalOhm_o : REAL, rIkKa_o : REAL, rPeakKa_o : REAL, rScMva_o : REAL, bBreakerAdequate_o : BOOL, bThermalOk_o : BOOL
r := FC_DL_DistShortCircuitMvaCalc(rSysMva := 1.0, rTrafoKva := 1.0, rTrafoUkPct := 1.0, rLineKm := 1.0, rLineROhmKm := 1.0, rLineXOhmKm := 1.0, rVnomKv := 1.0, rBreakerKa := 1.0, rZtotalOhm => rZtotalOhm_o, rIkKa => rIkKa_o, rPeakKa => rPeakKa_o, rScMva => rScMva_o, bBreakerAdequate => bBreakerAdequate_o, bThermalOk => bThermalOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rSysMva` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTrafoKva` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTrafoUkPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLineKm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
