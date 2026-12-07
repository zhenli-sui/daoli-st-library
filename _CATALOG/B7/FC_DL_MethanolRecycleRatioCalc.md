# FC_DL_MethanolRecycleRatioCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：v1.0 R105 ｜ 2026-12-01
- 溯源：待补

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLoopFlow` | `REAL` | — | 循环气量 [Nm3/h] 0~200000 / Loop flow |
| `rFreshFlow` | `REAL` | — | 新鲜气量 [Nm3/h] 0~100000 / Fresh flow |
| `rFreshFlowMin` | `REAL` | 100.0 | 新鲜气下限 [Nm3/h] 10~500 / Fresh min |
| `rInertPct` | `REAL` | — | 惰气含量 [%] 0~30 / Inert content |
| `rInertMax` | `REAL` | 18.0 | 惰气上限 [%] 10~25 / Inert max |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `bValid` | `BOOL` | — | 有效 [-] TRUE/FALSE / Valid |
| `rLoopRatio` | `REAL` | — | 循环比 [-] 0~15 / Loop ratio |
| `rOverallConvPct` | `REAL` | — | 总转化率 [%] 0~100 / Overall conversion |
| `bRatioHigh` | `BOOL` | — | 循环比偏高 [-] TRUE/FALSE / Ratio high |
| `bInertHigh` | `BOOL` | — | 惰气偏高 [-] TRUE/FALSE / Inert high |
| `rPurgeSuggestPct` | `REAL` | — | 建议弛放量 [%] 0~30 / Purge suggestion |

## 调用示例

```iecst
// 输出需声明同名变量：bValid_o : BOOL, rLoopRatio_o : REAL, rOverallConvPct_o : REAL, bRatioHigh_o : BOOL, bInertHigh_o : BOOL, rPurgeSuggestPct_o : REAL
r := FC_DL_MethanolRecycleRatioCalc(rLoopFlow := 1.0, rFreshFlow := 1.0, rFreshFlowMin := 1.0, rInertPct := 1.0, rInertMax := 1.0, bValid => bValid_o, rLoopRatio => rLoopRatio_o, rOverallConvPct => rOverallConvPct_o, bRatioHigh => bRatioHigh_o, bInertHigh => bInertHigh_o, rPurgeSuggestPct => rPurgeSuggestPct_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rLoopFlow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFreshFlow` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFreshFlowMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rInertPct` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
