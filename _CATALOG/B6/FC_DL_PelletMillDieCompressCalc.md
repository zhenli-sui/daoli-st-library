# FC_DL_PelletMillDieCompressCalc

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rHoleDia` | `REAL` | — | 模孔直径 [mm] 3.5~6 / Hole diameter |
| `rHoleLength` | `REAL` | — | 模孔有效长度 [mm] 10~80 / Effective hole length |
| `rReliefDia` | `REAL` | — | 减压孔直径 [mm] 4~10 / Relief hole diameter |
| `rFeedRate` | `REAL` | — | 喂料量 [t/h] 0~40 / Feed rate |
| `rDieSpeed` | `REAL` | — | 环模转速 [rpm] 100~400 / Die speed |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rCompressRatio` | `REAL` | — | 压缩比 [-] 0~30 / Compression ratio |
| `rDieLinearSpeed` | `REAL` | — | 环模线速 [m/s] 0~15 / Die linear speed |
| `rRiskLevel` | `INT` | — | 堵机风险等级 [-] 0/1/2 / Risk level |
| `bTooDense` | `BOOL` | — | 压缩比过大 [-] TRUE/FALSE / Too dense |
| `rRecommendDia` | `REAL` | — | 推荐孔径 [mm] 3~8 / Recommended dia |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rCompressRatio_o : REAL, rDieLinearSpeed_o : REAL, rRiskLevel_o : INT, bTooDense_o : BOOL, rRecommendDia_o : REAL
r := FC_DL_PelletMillDieCompressCalc(rHoleDia := 1.0, rHoleLength := 1.0, rReliefDia := 1.0, rFeedRate := 1.0, rDieSpeed := 1.0, bValid => bValid_o, rCompressRatio => rCompressRatio_o, rDieLinearSpeed => rDieLinearSpeed_o, rRiskLevel => rRiskLevel_o, bTooDense => bTooDense_o, rRecommendDia => rRecommendDia_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rHoleDia` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rHoleLength` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rReliefDia` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFeedRate` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
