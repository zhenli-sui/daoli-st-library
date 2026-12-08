# FC_DL_McProgramCycleEstimate

- 类型：**FC** ｜ 子库：DL_Process ｜ 主题桶：B7 ｜ 版本：1.0.0
- 溯源：道莅自研 · 依据 VDI 3200 加工时间构成（主切削 / 空行程 / 换刀 / 停顿）

## 接口

**输入**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCutLenMm` | `REAL` | — | 切削长度 [mm] |
| `rFeedMmMin` | `REAL` | — | 进给 [mm/min] |
| `rRapidLenMm` | `REAL` | — | 快移长度 [mm] |
| `rRapidMmMin` | `REAL` | — | 快移速度 [mm/min] |
| `nToolChange` | `INT` | — | 换刀次数 |
| `rTcSec` | `REAL` | — | 单次换刀 [s] |
| `rDwellSec` | `REAL` | — | 停顿 [s] |
| `rPartCount` | `REAL` | — | 每程序件数 |

**输出**

| 名称 | 类型 | 默认 | 说明 |
|---|---|---|---|
| `rCutSec` | `REAL` | — | 切削 [s] |
| `rAuxSec` | `REAL` | — | 辅助 [s] |
| `rCycleSec` | `REAL` | — | 单件节拍 [s] |
| `rBatchHour` | `REAL` | — | 100 件工时 [h] |

## 调用示例

```iecst
// 输出需声明同名变量：rCutSec_o : REAL, rAuxSec_o : REAL, rCycleSec_o : REAL, rBatchHour_o : REAL
r := FC_DL_McProgramCycleEstimate(rCutLenMm := 1.0, rFeedMmMin := 1.0, rRapidLenMm := 1.0, rRapidMmMin := 1.0, nToolChange := 1, rTcSec := 1.0, rDwellSec := 1.0, rPartCount := 1.0, rCutSec => rCutSec_o, rAuxSec => rAuxSec_o, rCycleSec => rCycleSec_o, rBatchHour => rBatchHour_o);
```

> 示例由接口自动派生，形参与类型与源码一致；编译验证状态见文末。

## 边界与异常测试计划

| 场景 | 输入位形 | 期望 | 状态 |
|---|---|---|---|
| `rCutLenMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rFeedMmMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRapidLenMm` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| `rRapidMmMin` 边界 | -1.0e6 / -1.0 / 0.0 / 1.0e-6 / 1.0 / 1.0e6 | 不溢出、不除零、状态码可诊断 | 待执行 |
| 除零 / 越界 | 分母或下标取 0 / 上界+1 | 返回错误码或钳位，不进入异常态 | 待执行 |
| 复位 / 重启 | Enable=FALSE → TRUE | 输出归零、状态回到 IDLE，无残留 | 待执行 |

## 运行时说明

- 扫描周期：见源码头部；持续型 FB 必须声明 Enable/Reset/Busy/Done/Error
- 目标环境：便携 IEC 61131-3（CODESYS 3.5 为参考实现）
