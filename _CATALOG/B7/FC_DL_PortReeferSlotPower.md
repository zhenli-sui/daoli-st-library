# FC_DL_PortReeferSlotPower

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 <冷藏箱堆场供电设计> 第 4 节同时率 与 GB 50054 低压配电设计

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nSlot40` | `INT` | — | 40 尺箱数 |
| `nSlot20` | `INT` | — | 20 尺箱数 |
| `rKw40` | `REAL` | — | 单箱功耗 [kW] |
| `rKw20` | `REAL` | — | 单箱功耗 [kW] |
| `rCoincidence` | `REAL` | — | 同时率 |
| `rTxKva` | `REAL` | — | 变压器容量 [kVA] |
| `rPf` | `REAL` | — | 功率因数 |
| `rReservePct` | `REAL` | — | 预留 [%] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rMarginPct` | `REAL` | — | 容量余量 [%] |
| `nAddable` | `INT` | — | 还可插入 40 尺箱数 |
| `bShortage` | `BOOL` | — | TRUE = 余量低于预留 |

## 调用示例

```iecst
// 输出需声明同名变量：rMarginPct_o : REAL, nAddable_o : INT, bShortage_o : BOOL
r := FC_DL_PortReeferSlotPower(nSlot40 := 1, nSlot20 := 1, rKw40 := 1.0, rKw20 := 1.0, rCoincidence := 1.0, rTxKva := 1.0, rPf := 1.0, rReservePct := 1.0, rMarginPct => rMarginPct_o, nAddable => nAddable_o, bShortage => bShortage_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nSlot40` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nSlot20` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rKw40` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rKw20` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
