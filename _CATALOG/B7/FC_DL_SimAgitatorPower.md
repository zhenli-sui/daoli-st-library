# FC_DL_SimAgitatorPower

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 Rushton/Oldshue《Mixing in the Process Industries》第 3 章（功率数

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rNp` | `REAL` | — |  |
| `rRho` | `REAL` | — |  |
| `rN` | `REAL` | — |  |
| `rD` | `REAL` | — |  |
| `rMu` | `REAL` | — |  |
| `rTankD` | `REAL` | — |  |
| `rVol` | `REAL` | — |  |
| `rMixNum` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rRe` | `REAL` | — | 搅拌雷诺数 |
| `rPowerW` | `REAL` | — | 轴功率 [W] |
| `rPowerPerM3` | `REAL` | — | 单位体积功率 [kW/m³] |
| `rTipSpeed` | `REAL` | — | 叶端线速度 [m/s] |
| `rMixTimeS` | `REAL` | — | 混合时间 θ95 [s] |
| `nRegime` | `INT` | — | 1=层流 2=过渡 3=湍流 |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：rRe_o : REAL, rPowerW_o : REAL, rPowerPerM3_o : REAL, rTipSpeed_o : REAL, rMixTimeS_o : REAL, nRegime_o : INT, bValid_o : BOOL
r := FC_DL_SimAgitatorPower(rNp := 1.0, rRho := 1.0, rN := 1.0, rD := 1.0, rMu := 1.0, rTankD := 1.0, rVol := 1.0, rMixNum := 1.0, rRe => rRe_o, rPowerW => rPowerW_o, rPowerPerM3 => rPowerPerM3_o, rTipSpeed => rTipSpeed_o, rMixTimeS => rMixTimeS_o, nRegime => nRegime_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rNp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRho` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rN` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rD` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
