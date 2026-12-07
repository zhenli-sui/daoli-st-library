# FC_DL_PharmaBatchYieldBalance

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 ICH Q7 第 6 章（物料平衡与收率核算）、GMP 2010 版 附录 2 第 9 章

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aIn` | `ARRAY[1..6] OF REAL` | — |  |
| `nInN` | `INT` | — |  |
| `aOut` | `ARRAY[1..6] OF REAL` | — |  |
| `nOutN` | `INT` | — |  |
| `rTolPct` | `REAL` | — |  |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rInTotal` | `REAL` | — |  |
| `rOutTotal` | `REAL` | — |  |
| `rYieldPct` | `REAL` | — | 段 2｜收率只认合格品（aOut[1]） |
| `rBalancePct` | `REAL` | — | 段 3｜物料平衡偏差与损耗率 |
| `rLossPct` | `REAL` | — |  |
| `bBalanceOk` | `BOOL` | — |  |
| `bNegative` | `BOOL` | — | 产出大于投入（虚增，必为记录错误） |
| `bValid` | `BOOL` | — |  |

## 调用示例

```iecst
// 输出需声明同名变量：rInTotal_o : REAL, rOutTotal_o : REAL, rYieldPct_o : REAL, rBalancePct_o : REAL, rLossPct_o : REAL, bBalanceOk_o : BOOL, bNegative_o : BOOL, bValid_o : BOOL
r := FC_DL_PharmaBatchYieldBalance(aIn := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nInN := 1, aOut := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], nOutN := 1, rTolPct := 1.0, rInTotal => rInTotal_o, rOutTotal => rOutTotal_o, rYieldPct => rYieldPct_o, rBalancePct => rBalancePct_o, rLossPct => rLossPct_o, bBalanceOk => bBalanceOk_o, bNegative => bNegative_o, bValid => bValid_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aIn` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nInN` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `aOut` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nOutN` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
