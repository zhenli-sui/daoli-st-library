# FC_DL_AsrsDoubleDeepReshuffleCost

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 GB/T 28576 货位布置与倒库作业约定、FEM 9.851 作业循环时间构成

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nBlockBoxes` | `INT` | — | 被挡箱数 |
| `rMoveCycle` | `REAL` | — | 单次搬运周期 [s] |
| `rAisleFactor` | `REAL` | — | 巷道占用系数 |
| `rSlotValue` | `REAL` | — | 货位时效价值 [s] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCostSec` | `REAL` | — | 倒库代价 [s] |
| `bWorthIt` | `BOOL` | — | 是否值得 |
| `nExtraMoves` | `INT` | — | 额外搬运次数 |

## 调用示例

```iecst
// 输出需声明同名变量：rCostSec_o : REAL, bWorthIt_o : BOOL, nExtraMoves_o : INT
r := FC_DL_AsrsDoubleDeepReshuffleCost(nBlockBoxes := 1, rMoveCycle := 1.0, rAisleFactor := 1.0, rSlotValue := 1.0, rCostSec => rCostSec_o, bWorthIt => bWorthIt_o, nExtraMoves => nExtraMoves_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nBlockBoxes` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rMoveCycle` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rAisleFactor` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rSlotValue` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
