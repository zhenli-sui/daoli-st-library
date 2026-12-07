# FC_DL_PlasScrewRecoveryCheck

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 4 章塑化单元

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rShotG` | `REAL` | — | 单模射出量 g / shot weight |
| `rCycleS` | `REAL` | — | 可用熔胶时间 s（≈冷却+开合模） / available time |
| `rCapacityKgh` | `REAL` | — | 机台塑化能力 kg/h / plasticising capacity |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rNeedKgh` | `REAL` | — | 需求塑化速率 kg/h / required rate |
| `rMargin` | `REAL` | — | 能力余量倍数 / margin |
| `iTier` | `INT` | — | 0 充足 1 不足 9 非法 / tier |

## 调用示例

```iecst
// 输出需声明同名变量：rNeedKgh_o : REAL, rMargin_o : REAL, iTier_o : INT
r := FC_DL_PlasScrewRecoveryCheck(rShotG := 1.0, rCycleS := 1.0, rCapacityKgh := 1.0, rNeedKgh => rNeedKgh_o, rMargin => rMargin_o, iTier => iTier_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rShotG` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCycleS` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rCapacityKgh` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
