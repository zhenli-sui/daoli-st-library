# FC_DL_CmDiagOilViscosityTrend

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · ASTM D445 运动黏度 / ASTM D4378 趋势判据

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rVbase` | `REAL` | — | 基线黏度 cSt@40C / baseline viscosity |
| `rVnow` | `REAL` | — | 实测黏度 cSt@40C / measured viscosity |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rDev` | `REAL` | — | 相对变化率 / deviation |
| `iTier` | `INT` | — | 0 正常 1 注意 2 严重 9 非法 / tier |
| `bThicken` | `BOOL` | — | 是否增稠方向 / thickening |

## 调用示例

```iecst
// 输出需声明同名变量：rDev_o : REAL, iTier_o : INT, bThicken_o : BOOL
r := FC_DL_CmDiagOilViscosityTrend(rVbase := 1.0, rVnow := 1.0, rDev => rDev_o, iTier => iTier_o, bThicken => bThicken_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rVbase` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rVnow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
