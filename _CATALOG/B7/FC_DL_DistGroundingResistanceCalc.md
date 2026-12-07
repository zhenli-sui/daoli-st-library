# FC_DL_DistGroundingResistanceCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 50065 交流电气装置的接地设计

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rRhoOhmM` | `REAL` | — | 土壤电阻率 [Ohm·m] |
| `rLenM` | `REAL` | — | 单根长度 [m] |
| `rDiaM` | `REAL` | — | 等效直径 [m]（角钢取等边宽） |
| `nRods` | `INT` | — | 根数 1~12 |
| `rSpacingRatio` | `REAL` | — | 间距/长度比 |
| `rSeasonK` | `REAL` | — | 季节系数（干季 1.2~1.5） |
| `rLimitOhm` | `REAL` | — | 要求值 [Ohm] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rSingleOhm` | `REAL` | — | 单根电阻 [Ohm] |
| `rTotalOhm` | `REAL` | — | 修正后总接地电阻 [Ohm] |
| `rUtilPct` | `REAL` | — | 相对限值的占用 [%] |
| `bOk` | `BOOL` | — | TRUE = 满足要求 |

## 调用示例

```iecst
// 输出需声明同名变量：rSingleOhm_o : REAL, rTotalOhm_o : REAL, rUtilPct_o : REAL, bOk_o : BOOL
r := FC_DL_DistGroundingResistanceCalc(rRhoOhmM := 1.0, rLenM := 1.0, rDiaM := 1.0, nRods := 1, rSpacingRatio := 1.0, rSeasonK := 1.0, rLimitOhm := 1.0, rSingleOhm => rSingleOhm_o, rTotalOhm => rTotalOhm_o, rUtilPct => rUtilPct_o, bOk => bOk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rRhoOhmM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLenM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDiaM` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nRods` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
