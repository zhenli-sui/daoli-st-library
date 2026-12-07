# FC_DL_DistProtectionCoordinationCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60364-4-43（过电流保护与选择性）、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rIpuUpSec` | `REAL` | — | 上级定值（二次侧）[A] |
| `rCtUpRatio` | `REAL` | — | 上级 CT 变比（一次/二次） |
| `rIpuDnSec` | `REAL` | — | 下级定值（二次侧）[A] |
| `rCtDnRatio` | `REAL` | — | 下级 CT 变比 |
| `rTFaultA` | `REAL` | — | 故障电流（一次侧）[A] |
| `rTUpS` | `REAL` | — | 上级动作时间 [s] |
| `rTDnS` | `REAL` | — | 下级动作时间 [s] |
| `rKMin` | `REAL` | — | 电流配合系数下限（典型 1.5） |
| `rTMarginS` | `REAL` | — | 时间级差要求 [s]（典型 0.3） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rKi` | `REAL` | — | 实际电流配合系数 |
| `rUpPuA` | `REAL` | — | 上级一次侧定值 [A] |
| `rDnPuA` | `REAL` | — | 下级一次侧定值 [A] |
| `rDtS` | `REAL` | — | 实际时间级差 [s] |
| `bTimeOk` | `BOOL` | — | TRUE = 时间级差满足 |
| `bCurrentOk` | `BOOL` | — | TRUE = 电流配合满足且有足够故障电流 |
| `bSelective` | `BOOL` | — | TRUE = 选择性成立 |

## 调用示例

```iecst
// 输出需声明同名变量：rKi_o : REAL, rUpPuA_o : REAL, rDnPuA_o : REAL, rDtS_o : REAL, bTimeOk_o : BOOL, bCurrentOk_o : BOOL, bSelective_o : BOOL
r := FC_DL_DistProtectionCoordinationCalc(rIpuUpSec := 1.0, rCtUpRatio := 1.0, rIpuDnSec := 1.0, rCtDnRatio := 1.0, rTFaultA := 1.0, rTUpS := 1.0, rTDnS := 1.0, rKMin := 1.0, rTMarginS := 1.0, rKi => rKi_o, rUpPuA => rUpPuA_o, rDnPuA => rDnPuA_o, rDtS => rDtS_o, bTimeOk => bTimeOk_o, bCurrentOk => bCurrentOk_o, bSelective => bSelective_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rIpuUpSec` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCtUpRatio` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rIpuDnSec` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCtDnRatio` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
