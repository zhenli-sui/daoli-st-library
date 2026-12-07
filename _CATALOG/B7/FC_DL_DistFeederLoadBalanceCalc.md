# FC_DL_DistFeederLoadBalanceCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB 50054 低压配电设计规范

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `aLoadKva` | `ARRAY[0..3] OF REAL` | — | 四条馈线实测负载 [kVA] |
| `rRatedKva` | `REAL` | — | 单条馈线额定 [kVA] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rAvgKva` | `REAL` | — | 平均负载 [kVA] |
| `rImbPct` | `REAL` | — | 不均衡度 [%] |
| `nHeaviest` | `INT` | — | 最重馈线号 1..4 |
| `rMaxUtilPct` | `REAL` | — | 最重馈线负载率 [%] |
| `rShiftKva` | `REAL` | — | 建议转供容量 [kVA] |
| `bBalanced` | `BOOL` | — | TRUE = 不均衡度与负载率均在允限内 |

## 调用示例

```iecst
// 输出需声明同名变量：rAvgKva_o : REAL, rImbPct_o : REAL, nHeaviest_o : INT, rMaxUtilPct_o : REAL, rShiftKva_o : REAL, bBalanced_o : BOOL
r := FC_DL_DistFeederLoadBalanceCalc(aLoadKva := [1.0, 1.0, 1.0, 1.0], rRatedKva := 1.0, rAvgKva => rAvgKva_o, rImbPct => rImbPct_o, nHeaviest => nHeaviest_o, rMaxUtilPct => rMaxUtilPct_o, rShiftKva => rShiftKva_o, bBalanced => bBalanced_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `aLoadKva` 边界 | 见类型范围 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRatedKva` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
