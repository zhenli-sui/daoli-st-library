# FC_DL_PlasClampForceCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据《塑料注射成型模具设计手册》锁模力与冷却章、VDI 2544 注塑工艺、ISO 294 试样、DIN 16770 应力开裂、树脂干燥一阶动力学（PA/PET/PC 吸湿曲线） · 第 5 章锁模力计算

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCavityMpa` | `REAL` | — | 型腔压力 MPa / cavity pressure |
| `rAreaCm2` | `REAL` | — | 单腔投影面积 cm2 / projected area |
| `iCavities` | `INT` | — | 腔数 / cavity count |
| `rSafety` | `REAL` | — | 安全系数 1.1~1.2 / safety factor |
| `rMachineKn` | `REAL` | — | 机台额定锁模力 kN / machine clamp |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rNeedKn` | `REAL` | — | 需求锁模力 kN / required force |
| `rUtil` | `REAL` | — | 利用率 / utilisation |
| `iTier` | `INT` | — | 0 正常 1 不足 2 过度 9 非法 / tier |

## 调用示例

```iecst
// 输出需声明同名变量：rNeedKn_o : REAL, rUtil_o : REAL, iTier_o : INT
r := FC_DL_PlasClampForceCalc(rCavityMpa := 1.0, rAreaCm2 := 1.0, iCavities := 1, rSafety := 1.0, rMachineKn := 1.0, rNeedKn => rNeedKn_o, rUtil => rUtil_o, iTier => iTier_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rCavityMpa` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAreaCm2` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `iCavities` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSafety` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
