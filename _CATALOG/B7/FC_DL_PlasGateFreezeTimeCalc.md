# FC_DL_PlasGateFreezeTimeCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 8 章保压与浇口冻结

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rGateTmm` | `REAL` | — | 浇口厚度 mm / gate thickness |
| `rAlpha` | `REAL` | — | 热扩散率 mm2/s / thermal diffusivity |
| `rMeltC` | `REAL` | — | 熔体温度 C / melt temp |
| `rMoldC` | `REAL` | — | 模温 C / mold temp |
| `rEjectC` | `REAL` | — | 顶出温度 C / eject temp |
| `rHoldS` | `REAL` | — | 设定保压时间 s / hold time |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rTfreeze` | `REAL` | — | 浇口冻结时间 s / freeze time |
| `rRatio` | `REAL` | — | 保压/冻结 / ratio |
| `iTier` | `INT` | — | 0 合适 1 不足 2 过长 9 非法 / tier |

## 调用示例

```iecst
// 输出需声明同名变量：rTfreeze_o : REAL, rRatio_o : REAL, iTier_o : INT
r := FC_DL_PlasGateFreezeTimeCalc(rGateTmm := 1.0, rAlpha := 1.0, rMeltC := 1.0, rMoldC := 1.0, rEjectC := 1.0, rHoldS := 1.0, rTfreeze => rTfreeze_o, rRatio => rRatio_o, iTier => iTier_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rGateTmm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAlpha` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMeltC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMoldC` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
