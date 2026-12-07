# FC_DL_DistCableThermalShortTimeCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60364-4-43 表 43.1（热稳定

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rIscA` | `REAL` | — | 短路电流有效值 [A] |
| `rClearS` | `REAL` | — | 保护全切除时间 [s]（含断路器分闸） |
| `rSectionMm2` | `REAL` | — | 现有导体截面 [mm2] |
| `rKCoeff` | `REAL` | — | 热稳定系数 k（PVC 铜 115 / XLPE 铜 143） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rSminMm2` | `REAL` | — | 最小允许截面 [mm2] |
| `rTmaxS` | `REAL` | — | 现有截面允许最长切除时间 [s] |
| `bThermalOk` | `BOOL` | — | TRUE = 热稳定通过 |
| `rMarginPct` | `REAL` | — | 截面裕度 [%]，负值表示不足 |

## 调用示例

```iecst
// 输出需声明同名变量：rSminMm2_o : REAL, rTmaxS_o : REAL, bThermalOk_o : BOOL, rMarginPct_o : REAL
r := FC_DL_DistCableThermalShortTimeCalc(rIscA := 1.0, rClearS := 1.0, rSectionMm2 := 1.0, rKCoeff := 1.0, rSminMm2 => rSminMm2_o, rTmaxS => rTmaxS_o, bThermalOk => bThermalOk_o, rMarginPct => rMarginPct_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rIscA` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rClearS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSectionMm2` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rKCoeff` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
