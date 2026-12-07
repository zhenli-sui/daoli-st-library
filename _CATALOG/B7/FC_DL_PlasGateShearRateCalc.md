# FC_DL_PlasGateShearRateCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 7 章浇口与剪切速率

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rGateW` | `REAL` | — | 浇口宽度 mm / gate width |
| `rGateH` | `REAL` | — | 浇口厚度 mm / gate thickness |
| `rShearMax` | `REAL` | — | 材料允许剪切速率 1/s / max shear rate |
| `rScrewD` | `REAL` | — | 螺杆直径 mm / screw diameter |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rQmax` | `REAL` | — | 最大体积流量 cm3/s / max flow |
| `rVelMax` | `REAL` | — | 最大螺杆推进速度 mm/s / max injection speed |
| `iTier` | `INT` | — | 0 可设定 1 偏慢 9 非法 / tier |

## 调用示例

```iecst
// 输出需声明同名变量：rQmax_o : REAL, rVelMax_o : REAL, iTier_o : INT
r := FC_DL_PlasGateShearRateCalc(rGateW := 1.0, rGateH := 1.0, rShearMax := 1.0, rScrewD := 1.0, rQmax => rQmax_o, rVelMax => rVelMax_o, iTier => iTier_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rGateW` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rGateH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rShearMax` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rScrewD` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
