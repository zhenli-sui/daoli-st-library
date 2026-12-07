# FC_DL_SpectroMscCalc

- 类型：**FC** ｜ 子库：DL_Algo ｜ 主题桶：B3 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `arSpectrum` | `T_DL_SpecVec256` | — | 样品光谱 [AU] 0~4 / Sample spectrum |
| `arReference` | `T_DL_SpecVec256` | — | 参考光谱 [AU] 0~4 / Reference spectrum |
| `nPointCount` | `INT` | 256 | 有效点数 [-] 2~256 / Point count |
| `rDenomMin` | `REAL` | 1.0E-9 | 方差下限 [AU2] 1E-12~1E-6 / Denominator floor |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `arMsc` | `T_DL_SpecVec256` | — | MSC 结果 [-] -2~2 / MSC result |
| `rSlopeA` | `REAL` | — | 乘性系数 a [-] 0~2 / Multiplicative a |
| `rOffsetB` | `REAL` | — | 加性系数 b [AU] -1~1 / Additive b |
| `bSlopeDev` | `BOOL` | — | 斜率偏离 [-] TRUE/FALSE / Slope deviation |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, arMsc_o : T_DL_SpecVec256, rSlopeA_o : REAL, rOffsetB_o : REAL, bSlopeDev_o : BOOL
r := FC_DL_SpectroMscCalc(arSpectrum := 0, arReference := 0, nPointCount := 1, rDenomMin := 1.0, bValid => bValid_o, arMsc => arMsc_o, rSlopeA => rSlopeA_o, rOffsetB => rOffsetB_o, bSlopeDev => bSlopeDev_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `arSpectrum` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `arReference` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPointCount` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDenomMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
