# FC_DL_PlasticExtrudGearPumpMatch

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <熔体齿轮泵选型手册> 第 3 节排量与容积效率 与 <挤出生产线调试规程> 泵段

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTargetKgH` | `REAL` | — | 目标产量 [kg/h] |
| `rDispCm3Rev` | `REAL` | — | 排量 [cm3/r] |
| `rDensityGcm3` | `REAL` | — | 熔体密度 [g/cm3] |
| `rVolEff` | `REAL` | — | 容积效率 [0~1] |
| `rRpmMax` | `REAL` | — | 最高转速 [r/min] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLoadPct` | `REAL` | — | 转速负载率 [%] |
| `bSaturated` | `BOOL` | — | TRUE = 泵转速到顶，压力波动将回来 |

## 调用示例

```iecst
// 输出需声明同名变量：rLoadPct_o : REAL, bSaturated_o : BOOL
r := FC_DL_PlasticExtrudGearPumpMatch(rTargetKgH := 1.0, rDispCm3Rev := 1.0, rDensityGcm3 := 1.0, rVolEff := 1.0, rRpmMax := 1.0, rLoadPct => rLoadPct_o, bSaturated => bSaturated_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rTargetKgH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDispCm3Rev` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDensityGcm3` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rVolEff` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
