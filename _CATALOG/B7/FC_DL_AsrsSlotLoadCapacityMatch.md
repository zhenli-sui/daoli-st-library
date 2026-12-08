# FC_DL_AsrsSlotLoadCapacityMatch

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 GB/T 28576 货架承载与货位分配条款、GB 50017 钢结构设计规范梁许用荷载条款

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rLayerCapKg` | `REAL` | — | 层许用 [kg] |
| `rLayerUsedKg` | `REAL` | — | 已占用 [kg] |
| `rLoadKg` | `REAL` | — | 本次货载 [kg] |
| `nLayerNo` | `INT` | — | 层号 |
| `rHeightDerate` | `REAL` | — | 高层折算 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rRemainKg` | `REAL` | — | 剩余 [kg] |
| `rUsePct` | `REAL` | — | 占用率 [%] |
| `bAllowed` | `BOOL` | — | 允许 |

## 调用示例

```iecst
// 输出需声明同名变量：rRemainKg_o : REAL, rUsePct_o : REAL, bAllowed_o : BOOL
r := FC_DL_AsrsSlotLoadCapacityMatch(rLayerCapKg := 1.0, rLayerUsedKg := 1.0, rLoadKg := 1.0, nLayerNo := 1, rHeightDerate := 1.0, rRemainKg => rRemainKg_o, rUsePct => rUsePct_o, bAllowed => bAllowed_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rLayerCapKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLayerUsedKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rLoadKg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nLayerNo` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
