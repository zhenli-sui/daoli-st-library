# FC_DL_AsrsStationBufferDepth

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 GB/T 28576 站台缓冲与作业节拍约定、VDI 3641 物流设备吞吐匹配

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nBufferSlots` | `INT` | — | 缓冲位数 |
| `nOccupied` | `INT` | — | 当前占用 |
| `rArriveSec` | `REAL` | — | 到达间隔 [s] |
| `rClearSec` | `REAL` | — | 清空间隔 [s] |
| `nBatchSize` | `INT` | — | 本批件数 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nFreeSlots` | `INT` | — | 空位 |
| `nCanAccept` | `INT` | — | 可接收 |
| `rBlockInSec` | `REAL` | — | 阻塞时刻 [s] |
| `bBlockNow` | `BOOL` | — | 已满 |

## 调用示例

```iecst
// 输出需声明同名变量：nFreeSlots_o : INT, nCanAccept_o : INT, rBlockInSec_o : REAL, bBlockNow_o : BOOL
r := FC_DL_AsrsStationBufferDepth(nBufferSlots := 1, nOccupied := 1, rArriveSec := 1.0, rClearSec := 1.0, nBatchSize := 1, nFreeSlots => nFreeSlots_o, nCanAccept => nCanAccept_o, rBlockInSec => rBlockInSec_o, bBlockNow => bBlockNow_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nBufferSlots` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nOccupied` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rArriveSec` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rClearSec` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
