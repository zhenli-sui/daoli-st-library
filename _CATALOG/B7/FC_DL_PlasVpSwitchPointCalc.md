# FC_DL_PlasVpSwitchPointCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 6 章 V/P 切换

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rShotCm3` | `REAL` | — | 射出体积 cm3 / shot volume |
| `rFlowCm3s` | `REAL` | — | 体积流量 cm3/s / flow rate |
| `rScrewArea` | `REAL` | — | 螺杆截面积 cm2 / screw area |
| `rTpressS` | `REAL` | — | 型腔压力到达时刻 s / pressure reached time |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTfill` | `REAL` | — | 理论填充时间 s / fill time |
| `rStroke` | `REAL` | — | 螺杆行程 cm / stroke |
| `rRatio` | `REAL` | — | 压力到达/填充时间 / ratio |
| `iTier` | `INT` | — | 0 准时 1 过早 2 过迟 9 非法 / tier |

## 调用示例

```iecst
// 输出需声明同名变量：rTfill_o : REAL, rStroke_o : REAL, rRatio_o : REAL, iTier_o : INT
r := FC_DL_PlasVpSwitchPointCalc(rShotCm3 := 1.0, rFlowCm3s := 1.0, rScrewArea := 1.0, rTpressS := 1.0, rTfill => rTfill_o, rStroke => rStroke_o, rRatio => rRatio_o, iTier => iTier_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rShotCm3` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFlowCm3s` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rScrewArea` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rTpressS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
