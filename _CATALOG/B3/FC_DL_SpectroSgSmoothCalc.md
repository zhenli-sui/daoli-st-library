# FC_DL_SpectroSgSmoothCalc

- 类型：**FC** ｜ 子库：DL_Algo ｜ 主题桶：B3 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `arSpectrum` | `T_DL_SpecVec256` | — | 原始光谱 [AU] 0~4 / Raw spectrum |
| `nPointCount` | `INT` | 256 | 有效点数 [-] 21~256 / Point count |
| `nWindow` | `INT` | 11 | 窗口点数 [-] 9/11/15/21 / Window |
| `nPolyOrder` | `INT` | 2 | 多项式阶 [-] 2~3 / Poly order |
| `rStepNm` | `REAL` | 2.0 | 波长步长 [nm] 1~4 / Wavelength step |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `arSmoothed` | `T_DL_SpecVec256` | — | 平滑谱 [AU] 0~4 / Smoothed |
| `arDeriv1` | `T_DL_SpecVec256` | — | 一阶导数 [AU/nm] -1~1 / First derivative |
| `rNoise` | `REAL` | — | 噪声估计 [AU] 0~1 / Noise |
| `bWindowInvalid` | `BOOL` | — | 窗口非法 [-] TRUE/FALSE / Window invalid |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, arSmoothed_o : T_DL_SpecVec256, arDeriv1_o : T_DL_SpecVec256, rNoise_o : REAL, bWindowInvalid_o : BOOL
r := FC_DL_SpectroSgSmoothCalc(arSpectrum := 0, nPointCount := 1, nWindow := 1, nPolyOrder := 1, rStepNm := 1.0, bValid => bValid_o, arSmoothed => arSmoothed_o, arDeriv1 => arDeriv1_o, rNoise => rNoise_o, bWindowInvalid => bWindowInvalid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `arSpectrum` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPointCount` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nWindow` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPolyOrder` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
