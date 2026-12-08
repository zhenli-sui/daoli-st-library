# FC_DL_McChipConveyorLoad

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 GB 5226.1 机床电气设备通用要求、机床排屑装置厂商额定输送量定义

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rMrrCm3Min` | `REAL` | — | 去除率 [cm^3/min] |
| `rDensity` | `REAL` | — | 密度 [kg/dm^3] |
| `rRatedKgMin` | `REAL` | — | 额定输送 [kg/min] |
| `rCarryOver` | `REAL` | — | 夹带系数 |
| `rBinCapKg` | `REAL` | — | 屑箱容量 [kg] |
| `rBinUsedKg` | `REAL` | — | 已装 [kg] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLoadPct` | `REAL` | — | 负载率 [%] |
| `rFullInMin` | `REAL` | — | 满箱时间 [min] |
| `bOverload` | `BOOL` | — | 超载 |

## 调用示例

```iecst
// 输出需声明同名变量：rLoadPct_o : REAL, rFullInMin_o : REAL, bOverload_o : BOOL
r := FC_DL_McChipConveyorLoad(rMrrCm3Min := 1.0, rDensity := 1.0, rRatedKgMin := 1.0, rCarryOver := 1.0, rBinCapKg := 1.0, rBinUsedKg := 1.0, rLoadPct => rLoadPct_o, rFullInMin => rFullInMin_o, bOverload => bOverload_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rMrrCm3Min` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDensity` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRatedKgMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCarryOver` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
