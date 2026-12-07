# FC_DL_DistDgSyncCheckCalc

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · clean-room · 依据 GB/T 2820.5 往复式内燃机驱动的

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rGridV` | `REAL` | — | 母线电压 [V] |
| `rGridHz` | `REAL` | — | 母线频率 [Hz] |
| `rGridPhaseDeg` | `REAL` | — | 母线相位 [deg] |
| `rDgV` | `REAL` | — | 发电侧电压 [V] |
| `rDgHz` | `REAL` | — | 发电侧频率 [Hz] |
| `rDgPhaseDeg` | `REAL` | — | 发电侧相位 [deg] |
| `rULimPct` | `REAL` | — | 压差限 [%]，柴发并网常取 5 |
| `rFLimHz` | `REAL` | — | 频差限 [Hz]，常取 0.2 |
| `rPhLimDeg` | `REAL` | — | 相角差限 [deg]，常取 10 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rVDiffPct` | `REAL` | — | 压差 [%] |
| `rFDiffHz` | `REAL` | — | 频差 [Hz] |
| `rPhDiffDeg` | `REAL` | — | 相角差绝对值 [deg] |
| `bSyncOk` | `BOOL` | — | TRUE = 三条同时满足，可发合闸令 |
| `nBlockReason` | `INT` | — | 0 无 ｜ 1 压差 ｜ 2 频差 ｜ 3 相角 |

## 调用示例

```iecst
// 输出需声明同名变量：rVDiffPct_o : REAL, rFDiffHz_o : REAL, rPhDiffDeg_o : REAL, bSyncOk_o : BOOL, nBlockReason_o : INT
r := FC_DL_DistDgSyncCheckCalc(rGridV := 1.0, rGridHz := 1.0, rGridPhaseDeg := 1.0, rDgV := 1.0, rDgHz := 1.0, rDgPhaseDeg := 1.0, rULimPct := 1.0, rFLimHz := 1.0, rPhLimDeg := 1.0, rVDiffPct => rVDiffPct_o, rFDiffHz => rFDiffHz_o, rPhDiffDeg => rPhDiffDeg_o, bSyncOk => bSyncOk_o, nBlockReason => nBlockReason_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rGridV` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rGridHz` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rGridPhaseDeg` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rDgV` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
