# FC_DL_RareEarthSepFactorCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rD1` | `REAL` | — | 元素1 分配比 [-] 0.01~100 / Distribution ratio 1 |
| `rD2` | `REAL` | — | 元素2 分配比 [-] 0.01~100 / Distribution ratio 2 |
| `rDmin` | `REAL` | 1.0E-4 | 分配比下限 [-] 1E-6~1E-2 / Ratio floor |
| `nStageCount` | `INT` | — | 实际级数 [-] 1~80 / Actual stage count |
| `rPurityTarget` | `REAL` | 0.999 | 目标纯度 [-] 0.9~0.9999 / Purity target |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rSepFactor` | `REAL` | — | 分离系数 beta [-] 1~10 / Separation factor |
| `rRequiredStages` | `REAL` | — | 理论级数 [-] 0~200 / Required stages |
| `bStageShortage` | `BOOL` | — | 级数不足 [-] TRUE/FALSE / Stage shortage |
| `rPurityEst` | `REAL` | — | 估算纯度 [-] 0~1 / Estimated purity |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rSepFactor_o : REAL, rRequiredStages_o : REAL, bStageShortage_o : BOOL, rPurityEst_o : REAL
r := FC_DL_RareEarthSepFactorCalc(rD1 := 1.0, rD2 := 1.0, rDmin := 1.0, nStageCount := 1, rPurityTarget := 1.0, bValid => bValid_o, rSepFactor => rSepFactor_o, rRequiredStages => rRequiredStages_o, bStageShortage => bStageShortage_o, rPurityEst => rPurityEst_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rD1` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rD2` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDmin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nStageCount` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
