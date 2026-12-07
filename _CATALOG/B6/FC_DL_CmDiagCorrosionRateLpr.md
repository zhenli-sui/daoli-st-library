# FC_DL_CmDiagCorrosionRateLpr

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 ISO 13381-1 状态监测与诊断、ASTM D4378 汽轮机油监测、IEC 60422 绝缘油、IEEE C57.104 DGA、NACE SP0169 腐蚀控制、API 570 剩余寿命、SKF 轴承润滑脂寿命温度系数、ANSI/ASA S2.75 轴对中公差 · NACE SP0775 LPR 法（Stern-Geary）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rRp` | `REAL` | — | 极化电阻 Ω·cm2 / polarisation resistance |
| `rBetaMv` | `REAL` | — | Stern-Geary 常数 mV / B value |
| `rEw` | `REAL` | — | 当量重量 g/eq / equivalent weight |
| `rRho` | `REAL` | — | 密度 g/cm3 / density |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rIcorrUa` | `REAL` | — | 腐蚀电流密度 uA/cm2 / icorr |
| `rCr` | `REAL` | — | 腐蚀速率 mm/a / corrosion rate |
| `iTier` | `INT` | — | 0 轻微 1 中等 2 严重 3 极重 9 非法 / tier |

## 调用示例

```iecst
// 输出需声明同名变量：rIcorrUa_o : REAL, rCr_o : REAL, iTier_o : INT
r := FC_DL_CmDiagCorrosionRateLpr(rRp := 1.0, rBetaMv := 1.0, rEw := 1.0, rRho := 1.0, rIcorrUa => rIcorrUa_o, rCr => rCr_o, iTier => iTier_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rRp` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rBetaMv` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rEw` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRho` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
