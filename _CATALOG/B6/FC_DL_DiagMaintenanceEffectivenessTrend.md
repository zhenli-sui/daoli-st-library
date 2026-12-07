# FC_DL_DiagMaintenanceEffectivenessTrend

- 类型：**FC** ｜ 子库：DL_Device ｜ 主题桶：B6 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 IEC 60300-3-3 寿命周期费用分析、

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aRate` | `ARRAY[0..5] OF REAL` | — | 连续 6 个月复发率 [%]，旧→新；空月填 -1 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rSlope` | `REAL` | — | 斜率 [%/月] |
| `rIntercept` | `REAL` | — | 截距 [%] |
| `rMeanPct` | `REAL` | — | 6 个月均值 [%] |
| `nTrend` | `INT` | — | 0 改善 ｜ 1 稳定 ｜ 2 变差 ｜ 3 恶化 |
| `bIneffective` | `BOOL` | — | TRUE = 维护方向可能错了 |

## 调用示例

```iecst
// 输出需声明同名变量：rSlope_o : REAL, rIntercept_o : REAL, rMeanPct_o : REAL, nTrend_o : INT, bIneffective_o : BOOL
r := FC_DL_DiagMaintenanceEffectivenessTrend(aRate := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], rSlope => rSlope_o, rIntercept => rIntercept_o, rMeanPct => rMeanPct_o, nTrend => nTrend_o, bIneffective => bIneffective_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aRate` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
