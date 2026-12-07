# FC_DL_DistTransformerLossTocCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB 20052 电力变压器能效限定值

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPrice1Yuan` | `REAL` | — | 1 号购置价 [元] |
| `rP0W1` | `REAL` | — | 1 号空载损耗 [W] |
| `rPkW1` | `REAL` | — | 1 号负载损耗（额定）[W] |
| `rPrice2Yuan` | `REAL` | — | 2 号购置价 [元] |
| `rP0W2` | `REAL` | — | 2 号空载损耗 [W] |
| `rPkW2` | `REAL` | — | 2 号负载损耗 [W] |
| `rLoadFactor` | `REAL` | — | 平均负载系数 β（0~1） |
| `rHoursY` | `REAL` | — | 年运行小时 [h] |
| `rPriceKwh` | `REAL` | — | 电价 [元/kWh] |
| `rYears` | `REAL` | — | 寿命期 [年] |
| `rDiscount` | `REAL` | — | 折现率（小数） |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rToc1Yuan` | `REAL` | — | 1 号总拥有费用 [元] |
| `rToc2Yuan` | `REAL` | — | 2 号总拥有费用 [元] |
| `rDiffYuan` | `REAL` | — | TOC1 - TOC2，负值表示 1 号更省 |
| `nBetter` | `INT` | — | 1 或 2，TOC 更低者 |

## 调用示例

```iecst
// 输出需声明同名变量：rToc1Yuan_o : REAL, rToc2Yuan_o : REAL, rDiffYuan_o : REAL, nBetter_o : INT
r := FC_DL_DistTransformerLossTocCalc(rPrice1Yuan := 1.0, rP0W1 := 1.0, rPkW1 := 1.0, rPrice2Yuan := 1.0, rP0W2 := 1.0, rPkW2 := 1.0, rLoadFactor := 1.0, rHoursY := 1.0, rPriceKwh := 1.0, rYears := 1.0, rDiscount := 1.0, rToc1Yuan => rToc1Yuan_o, rToc2Yuan => rToc2Yuan_o, rDiffYuan => rDiffYuan_o, nBetter => nBetter_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rPrice1Yuan` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rP0W1` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPkW1` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rPrice2Yuan` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
