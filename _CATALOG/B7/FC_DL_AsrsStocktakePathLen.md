# FC_DL_AsrsStocktakePathLen

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 GB/T 28576 库存盘点作业约定、FEM 9.851 行程时间构成

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `nAisles` | `INT` | — | 巷数 |
| `nColsPerAisle` | `INT` | — | 列数 |
| `rColPitch` | `REAL` | — | 列距 [m] |
| `nLayers` | `INT` | — | 层数 |
| `nMode` | `INT` | — | 1 蛇形 2 逐列 |
| `rStopSec` | `REAL` | — | 单停位 [s] |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rPathM` | `REAL` | — | 行走总长 [m] |
| `rManHour` | `REAL` | — | 工时 [h] |

## 调用示例

```iecst
// 输出需声明同名变量：rPathM_o : REAL, rManHour_o : REAL
r := FC_DL_AsrsStocktakePathLen(nAisles := 1, nColsPerAisle := 1, rColPitch := 1.0, nLayers := 1, nMode := 1, rStopSec := 1.0, rPathM => rPathM_o, rManHour => rManHour_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `nAisles` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nColsPerAisle` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rColPitch` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `nLayers` 边界 | -32768 / -1 / 0 / 1 / 32767 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
