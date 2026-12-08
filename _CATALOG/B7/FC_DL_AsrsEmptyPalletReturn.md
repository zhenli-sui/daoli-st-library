# FC_DL_AsrsEmptyPalletReturn

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 GB/T 28576 托盘循环与站台缓冲约定、GB/T 2934 联运通用平托盘尺寸与作业要求

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nOutbound` | `INT` | — | 出库件数 |
| `nInbound` | `INT` | — | 入库件数 |
| `nBufferSlots` | `INT` | — | 缓存位 |
| `nPerTrip` | `INT` | — | 单车装载 |
| `rDelayMin` | `REAL` | — | 回收延迟 [min] |
| `rPeriodMin` | `REAL` | — | 统计时长 [min] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nNetEmpty` | `INT` | — | 净增量 |
| `nTripsNeed` | `INT` | — | 需趟数 |
| `bBufferRisk` | `BOOL` | — | 溢出风险 |

## 调用示例

```iecst
// 输出需声明同名变量：nNetEmpty_o : INT, nTripsNeed_o : INT, bBufferRisk_o : BOOL
r := FC_DL_AsrsEmptyPalletReturn(nOutbound := 1, nInbound := 1, nBufferSlots := 1, nPerTrip := 1, rDelayMin := 1.0, rPeriodMin := 1.0, nNetEmpty => nNetEmpty_o, nTripsNeed => nTripsNeed_o, bBufferRisk => bBufferRisk_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nOutbound` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nInbound` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nBufferSlots` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nPerTrip` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
