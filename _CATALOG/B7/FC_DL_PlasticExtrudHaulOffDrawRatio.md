# FC_DL_PlasticExtrudHaulOffDrawRatio

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <挤出牵引装置操作手册> 第 2 节线速匹配 与 <流延/吹膜工艺> 出料线速定义

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rOutKgH` | `REAL` | — | 产量 [kg/h] |
| `rDensityGcm3` | `REAL` | — | 熔体密度 [g/cm3] |
| `rDieWidthMm` | `REAL` | — | 口模宽度 [mm] |
| `rLipGapMm` | `REAL` | — | 唇间隙 [mm] |
| `rHaulMpm` | `REAL` | — | 牵引线速 [m/min] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rVDueMpm` | `REAL` | — | 出料线速 [m/min] |
| `bDrHigh` | `BOOL` | — | TRUE = 拉伸比超过 20（易纵裂） |

## 调用示例

```iecst
// 输出需声明同名变量：rVDueMpm_o : REAL, bDrHigh_o : BOOL
r := FC_DL_PlasticExtrudHaulOffDrawRatio(rOutKgH := 1.0, rDensityGcm3 := 1.0, rDieWidthMm := 1.0, rLipGapMm := 1.0, rHaulMpm := 1.0, rVDueMpm => rVDueMpm_o, bDrHigh => bDrHigh_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rOutKgH` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDensityGcm3` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDieWidthMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLipGapMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
